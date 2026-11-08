import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:sub_vigil/notifications/push_client.dart';

class PushController extends ChangeNotifier with WidgetsBindingObserver {
  final PushClient _client;
  late final StreamSubscription<String> _tokenSubscription;
  bool _enabled = false;
  bool _busy = false;
  bool _disposed = false;
  String? _token;
  String? _error;

  PushController(this._client) {
    WidgetsBinding.instance.addObserver(this);
    _tokenSubscription = _client.tokenRefresh.listen((token) {
      if (_disposed || !_enabled) return;
      _token = token;
      _error = null;
      notifyListeners();
    });
    unawaited(refresh());
  }

  bool get enabled => _enabled;
  bool get busy => _busy;
  String? get token => _token;
  String? get error => _error;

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

  Future<void> _run(Future<void> Function() action) async {
    if (_busy || _disposed) return;
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      await action();
    } catch (_) {
      _error = 'Could not update push notifications. Please try again.';
    } finally {
      _busy = false;
      if (!_disposed) notifyListeners();
    }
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
