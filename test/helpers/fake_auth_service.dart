import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sub_vigil/auth/auth_service.dart';

class TestUser extends Fake implements User {
  @override
  final String uid;
  @override
  final String? email;
  @override
  final String? displayName;
  TestUser({
    this.uid = 'test-user',
    this.email = 'test@example.com',
    this.displayName,
  });
}

class FakeAuthService implements AuthService {
  final _changes = StreamController<User?>.broadcast();
  User? currentUser;
  final bool emitInitial;
  Object? nextError;
  Completer<void>? pending;
  int signInCalls = 0;
  int registerCalls = 0;
  int signOutCalls = 0;
  String? lastEmail;
  String? lastPassword;

  FakeAuthService({this.currentUser, this.emitInitial = true});
  FakeAuthService.signedIn() : this(currentUser: TestUser());

  @override
  Stream<User?> get authStateChanges async* {
    if (emitInitial) yield currentUser;
    yield* _changes.stream;
  }

  void emitUser(User? user) {
    currentUser = user;
    _changes.add(user);
  }

  Future<void> _wait() async {
    if (pending != null) await pending!.future;
    final error = nextError;
    nextError = null;
    if (error != null) throw error;
  }

  @override
  Future<void> signIn(String email, String password) async {
    signInCalls++;
    lastEmail = email;
    lastPassword = password;
    await _wait();
    emitUser(TestUser(email: email));
  }

  @override
  Future<void> register(String email, String password) async {
    registerCalls++;
    lastEmail = email;
    lastPassword = password;
    await _wait();
    emitUser(TestUser(email: email));
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
    await _wait();
    emitUser(null);
  }

  Future<void> dispose() => _changes.close();
}
