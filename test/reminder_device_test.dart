import 'dart:async';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sub_vigil/auth/auth_controller.dart';
import 'package:sub_vigil/notifications/push_client.dart';
import 'package:sub_vigil/notifications/push_controller.dart';
import 'package:sub_vigil/notifications/reminder_device_repository.dart';

import 'helpers/fake_auth_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'stores one device with owner and IANA zone, and rebinds on account change',
    () async {
      final db = FakeFirebaseFirestore();
      final devices = FirestoreReminderDeviceRepository(
        firestore: db,
        timeZone: () async => 'America/Los_Angeles',
      );
      await devices.register('alice', 'private-token');
      await devices.register('bob', 'private-token');
      final snapshot = await db.collection('reminderDevices').get();
      expect(snapshot.docs, hasLength(1));
      expect(snapshot.docs.single.data()['uid'], 'bob');
      expect(snapshot.docs.single.data()['timeZone'], 'America/Los_Angeles');
      await devices.remove('private-token');
      expect((await db.collection('reminderDevices').get()).docs, isEmpty);
    },
  );

  test(
    'syncs login and refreshed tokens, and removes registrations on opt-out/sign-out',
    () async {
      final db = FakeFirebaseFirestore();
      final client = _Push();
      final devices = FirestoreReminderDeviceRepository(
        firestore: db,
        timeZone: () async => 'UTC',
      );
      final push = PushController(client, devices: devices);
      addTearDown(push.dispose);
      addTearDown(client.close);
      push.setUser('alice');
      await push.refresh();
      expect(
        (await db.collection('reminderDevices').get()).docs.single
            .data()['uid'],
        'alice',
      );
      client.token = 'refreshed-token';
      client.refreshes.add(client.token);
      await Future<void>.delayed(Duration.zero);
      await push.refresh();
      final records = (await db.collection('reminderDevices').get()).docs;
      expect(records, hasLength(1));
      expect(records.single.data()['token'], 'refreshed-token');
      await push.setEnabled(false);
      expect((await db.collection('reminderDevices').get()).docs, isEmpty);
      await push.setEnabled(true);
      await push.prepareSignOut();
      expect((await db.collection('reminderDevices').get()).docs, isEmpty);
      expect(push.token, isNull);
      push.setUser('bob');
      await push.refresh();
      expect(
        (await db.collection('reminderDevices').get()).docs.single
            .data()['uid'],
        'bob',
      );
    },
  );

  test(
    'cloud registration failure is visible and a later refresh retries',
    () async {
      final client = _Push();
      final devices = _FailingDevices();
      final push = PushController(client, devices: devices);
      addTearDown(push.dispose);
      addTearDown(client.close);
      push.setUser('alice');
      await push.refresh();
      expect(push.error, isNotNull);
      devices.failing = false;
      await push.refresh();
      expect(push.error, isNull);
      expect(devices.owner, 'alice');
    },
  );

  test(
    'sign-out disconnects cloud reminders before authentication is removed',
    () async {
      final service = FakeAuthService.signedIn();
      var disconnected = false;
      final auth = AuthController(
        service,
        beforeSignOut: () async {
          expect(service.currentUser, isNotNull);
          disconnected = true;
        },
      );
      addTearDown(service.dispose);
      addTearDown(auth.dispose);
      await Future<void>.delayed(Duration.zero);
      expect(await auth.signOut(), isTrue);
      await Future<void>.delayed(Duration.zero);
      expect(disconnected, isTrue);
      expect(auth.uid, isNull);
    },
  );

  test(
    'a failed reminder disconnect leaves the account signed in for retry',
    () async {
      final service = FakeAuthService.signedIn();
      final auth = AuthController(
        service,
        beforeSignOut: () async {
          throw StateError('offline');
        },
      );
      addTearDown(service.dispose);
      addTearDown(auth.dispose);
      await Future<void>.delayed(Duration.zero);
      expect(await auth.signOut(), isFalse);
      expect(service.signOutCalls, 0);
      expect(auth.uid, isNotNull);
      expect(auth.error, isNotNull);
    },
  );
}

class _Push implements PushClient {
  String token = 'first-token';
  final refreshes = StreamController<String>.broadcast();
  @override
  bool autoInitEnabled = true;
  @override
  Future<bool> hasPermission() async => true;
  @override
  Future<bool> requestPermission() async => true;
  @override
  Future<String?> getToken() async => token;
  @override
  Future<void> deleteToken() async {}
  @override
  Future<void> setAutoInitEnabled(bool value) async => autoInitEnabled = value;
  @override
  Stream<String> get tokenRefresh => refreshes.stream;
  @override
  Stream<RemoteMessage> get foregroundMessages => const Stream.empty();
  @override
  Stream<RemoteMessage> get openedMessages => const Stream.empty();
  @override
  Future<RemoteMessage?> getInitialMessage() async => null;
  Future<void> close() => refreshes.close();
}

class _FailingDevices implements ReminderDeviceRepository {
  bool failing = true;
  String? owner;
  @override
  Future<void> register(String uid, String token) async {
    if (failing) throw StateError('offline');
    owner = uid;
  }

  @override
  Future<void> remove(String token) async => owner = null;
}
