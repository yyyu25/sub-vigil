import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:sub_vigil/notifications/push_client.dart';
import 'package:sub_vigil/notifications/reminder_device_repository.dart';

class PushController extends ChangeNotifier with WidgetsBindingObserver {
  final PushClient _client;
  final ReminderDeviceRepository? _devices;
  Future<void> _pending = Future.value();
  String? _uid;
  String? _registeredToken;
  late final StreamSubscription<String> _tokenSubscription;
  bool _enabled = false;
  bool _busy = false;
  bool _disposed = false;
  String? _token;
  String? _error;

  PushController(this._client, {ReminderDeviceRepository? devices})
    : _devices = devices {
    WidgetsBinding.instance.addObserver(this);
    _tokenSubscription = _client.tokenRefresh.listen((token) {
      if (_disposed || !_enabled) return;
      unawaited(_run(() async => _token = token));
    });
    unawaited(refresh());
  }

  bool get enabled => _enabled;
  bool get busy => _busy;
  String? get token => _token;
  String? get error => _error;

  void setUser(String? uid) {
    final previous = _uid;
    _uid = uid;
    if (uid == null && previous != null) {
      // Also invalidate the old token if authentication expired externally.
      unawaited(
        _run(() async {
          await _client.deleteToken();
          _token = null;
          try {
            await _removeRegistration();
          } catch (_) {
            // The expired session may no longer delete its record. The sender
            // removes this invalid token when FCM rejects it.
            _registeredToken = null;
          }
        }),
      );
    } else {
      unawaited(
        _run(() async {
          if (_enabled && _token == null) _token = await _client.getToken();
        }),
      );
    }
  }

  Future<void> prepareSignOut() async {
    var removed = false;
    await _run(() async {
      await _removeRegistration();
      if (_token != null) await _client.deleteToken();
      _token = null;
      _uid = null;
      removed = true;
    });
    if (!removed) {
      throw StateError('Could not disconnect reminders. Try again.');
    }
  }

  Future<void> _removeRegistration() async {
    final token = _registeredToken;
    if (token == null) return;
    await _devices?.remove(token);
    _registeredToken = null;
  }

  Future<void> _syncRegistration() async {
    if (_devices == null) return;
    final token = _enabled ? _token : null;
    if (_registeredToken != null &&
        (_registeredToken != token || _uid == null)) {
      await _removeRegistration();
    }
    final uid = _uid;
    if (uid != null && token != null) {
      await _devices.register(uid, token);
      _registeredToken = token;
    }
  }

  Future<void> refresh() => _run(() async {
    // The SDK persists auto-init on this device. Don't request permission at launch.
    _enabled = _client.autoInitEnabled && await _client.hasPermission();
    _token = _enabled ? await _client.getToken() : null;
  });

  Future<void> setEnabled(bool enabled) => _run(() async {
    if (enabled) {
      if (!await _client.requestPermission()) {
        _error =
            'Allow SubVigil notifications in Android Settings to enable push.';
        return;
      }
      await _client.setAutoInitEnabled(true);
      _enabled = true;
      _token = await _client.getToken();
    } else {
      await _removeRegistration();
      // Turning off the app switch also invalidates the device's FCM token.
      await _client.setAutoInitEnabled(false);
      try {
        await _client.deleteToken();
      } catch (_) {
        await _client.setAutoInitEnabled(true);
        rethrow;
      }
      _enabled = false;
      _token = null;
    }
  });

  Future<void> _run(Future<void> Function() action) {
    // Auth changes, token refresh and lifecycle events can arrive together.
    // Serialize them so an older registration cannot replace the current one.
    _pending = _pending.then((_) async {
      if (_disposed) return;
      _busy = true;
      _error = null;
      notifyListeners();
      try {
        await action();
        if (!_disposed) await _syncRegistration();
      } catch (_) {
        _error = 'Could not update push notifications. Please try again.';
      } finally {
        _busy = false;
        if (!_disposed) notifyListeners();
      }
    });
    return _pending;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(refresh());
  }

  @override
  void dispose() {
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_tokenSubscription.cancel());
    super.dispose();
  }
}
