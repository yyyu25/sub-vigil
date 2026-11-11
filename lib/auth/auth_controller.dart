import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:sub_vigil/auth/auth_service.dart';

class AuthController extends ChangeNotifier {
  final AuthService _service;
  final Future<void> Function()? beforeSignOut;
  late final StreamSubscription<User?> _subscription;
  User? _user;
  bool _initialized = false;
  bool _busy = false;
  bool _disposed = false;
  String? _error;

  AuthController(this._service, {this.beforeSignOut}) {
    _subscription = _service.authStateChanges.listen(
      (user) {
        if (_disposed) return;
        _user = user;
        _initialized = true;
        notifyListeners();
      },
      onError: (Object error) {
        if (_disposed) return;
        _user = null;
        _initialized = true;
        _error = 'Could not restore your session. Please sign in again.';
        notifyListeners();
      },
    );
  }

  User? get user => _user;
  String? get uid => _user?.uid;
  bool get initialized => _initialized;
  bool get busy => _busy;
  String? get error => _error;

  Future<bool> signIn(String email, String password) =>
      _run(() => _service.signIn(email.trim(), password));

  Future<bool> register(String email, String password) =>
      _run(() => _service.register(email.trim(), password));

  Future<bool> signOut() => _run(() async {
    await beforeSignOut?.call();
    await _service.signOut();
  });

  void clearError() {
    if (_error == null || _disposed) return;
    _error = null;
    notifyListeners();
  }

  Future<bool> _run(Future<void> Function() action) async {
    if (_busy || _disposed) return false;
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      await action();
      return true;
    } on FirebaseAuthException catch (error) {
      _error = switch (error.code) {
        'invalid-credential' ||
        'wrong-password' ||
        'user-not-found' => 'The email or password is incorrect.',
        'email-already-in-use' =>
          'An account already uses this email. Sign in instead.',
        'invalid-email' => 'Enter a valid email address.',
        'weak-password' || 'password-does-not-meet-requirements' =>
          'Choose a stronger password that meets the account requirements.',
        'network-request-failed' => 'Check your connection and try again.',
        'too-many-requests' => 'Too many attempts. Please try again later.',
        'user-disabled' => 'This account has been disabled.',
        'operation-not-allowed' =>
          'Email and password sign-in is not enabled for this app.',
        _ => 'Could not complete this request. Please try again.',
      };
    } catch (_) {
      _error = 'Could not connect. Please try again.';
    } finally {
      _busy = false;
      if (!_disposed) notifyListeners();
    }
    return false;
  }

  @override
  void dispose() {
    _disposed = true;
    _subscription.cancel();
    super.dispose();
  }
}
