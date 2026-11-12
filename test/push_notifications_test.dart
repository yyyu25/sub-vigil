import 'dart:async';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sub_vigil/data/firestore_subscription_repository.dart';
import 'package:sub_vigil/main.dart';
import 'package:sub_vigil/startup/app_startup.dart';
import 'package:sub_vigil/startup/splash_screen.dart';
import 'package:sub_vigil/notifications/push_client.dart';
import 'package:sub_vigil/widgets/bottom_navigation.dart';
import 'package:sub_vigil/widgets/header.dart';

import 'helpers/fake_auth_service.dart';

const _testMessage = RemoteMessage(
  notification: RemoteNotification(
    title: 'Upcoming bill',
    body: 'A payment is due soon.',
  ),
);

class _FakePushClient implements PushClient {
  @override
  bool autoInitEnabled;
  bool allowed;
  final RemoteMessage? initialMessage;
  int permissionRequests = 0;
  int tokenRequests = 0;
  int tokenDeletions = 0;
  final foreground = StreamController<RemoteMessage>.broadcast();
  final opened = StreamController<RemoteMessage>.broadcast();

  _FakePushClient({
    this.autoInitEnabled = false,
    this.allowed = false,
    this.initialMessage,
  });

  @override
  Future<bool> hasPermission() async => allowed;

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return allowed;
  }

  @override
  Future<void> setAutoInitEnabled(bool enabled) async {
    autoInitEnabled = enabled;
  }

  @override
  Future<String?> getToken() async {
    tokenRequests++;
    return 'test-registration-token';
  }

  @override
  Future<void> deleteToken() async {
    tokenDeletions++;
  }

  @override
  Stream<String> get tokenRefresh => const Stream.empty();

  @override
  Stream<RemoteMessage> get foregroundMessages => foreground.stream;

  @override
  Stream<RemoteMessage> get openedMessages => opened.stream;

  @override
  Future<RemoteMessage?> getInitialMessage() async => initialMessage;

  Future<void> dispose() async {
    await foreground.close();
    await opened.close();
  }
}

Future<void> _openApp(
  WidgetTester tester,
  _FakePushClient client, {
  FakeAuthService? auth,
  bool withStartup = false,
}) async {
  tester.view.physicalSize = const Size(412, 892);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final authService = auth ?? FakeAuthService.signedIn();
  addTearDown(authService.dispose);
  addTearDown(client.dispose);
  final firestore = FakeFirebaseFirestore();
  Widget createApp() => MyApp(
    authService: authService,
    pushClient: client,
    subscriptionRepositoryBuilder: (uid) =>
        FirestoreSubscriptionRepository(firestore: firestore, uid: uid),
  );
  await tester.pumpWidget(
    withStartup
        ? AppStartup(initialize: () async {}, createApp: createApp)
        : createApp(),
  );
  await tester.pumpAndSettle();
}

Future<void> _openTab(WidgetTester tester, String name) async {
  await tester.tap(
    find.descendant(
      of: find.byType(BottomNavigation),
      matching: find.text(name),
    ),
  );
  await tester.pumpAndSettle();
}

String _header(WidgetTester tester) =>
    tester.widget<Header>(find.byType(Header)).title;

void main() {
  testWidgets('cold notification destination survives the animated startup', (
    tester,
  ) async {
    final client = _FakePushClient(
      autoInitEnabled: true,
      allowed: true,
      initialMessage: _testMessage,
    );
    await _openApp(tester, client, withStartup: true);
    expect(find.byType(SplashScreen), findsNothing);
    expect(_header(tester), 'Subscriptions');
    await _openTab(tester, 'Settings');
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.byType(SplashScreen), findsNothing);
    expect(_header(tester), 'Settings');
  });

  testWidgets('a reminder addressed to another account is ignored', (
    tester,
  ) async {
    final client = _FakePushClient(autoInitEnabled: true, allowed: true);
    await _openApp(tester, client);
    await _openTab(tester, 'Settings');
    const otherAccount = RemoteMessage(
      data: {'uid': 'different-user'},
      notification: RemoteNotification(
        title: 'Private reminder',
        body: 'Other account',
      ),
    );
    client.foreground.add(otherAccount);
    client.opened.add(otherAccount);
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
    expect(_header(tester), 'Settings');
  });

  testWidgets(
    'Settings requests permission on opt-in and unregisters on opt-out',
    (tester) async {
      final client = _FakePushClient();
      await _openApp(tester, client);
      expect(client.permissionRequests, 0);
      expect(client.tokenRequests, 0);
      await _openTab(tester, 'Settings');
      final toggle = find.byKey(const Key('notifications-switch'));
      await tester.ensureVisible(toggle);
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(tester.widget<Switch>(toggle).value, isFalse);
      expect(
        find.textContaining('Allow SubVigil notifications'),
        findsOneWidget,
      );
      expect(client.tokenRequests, 0);

      client.allowed = true;
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(tester.widget<Switch>(toggle).value, isTrue);
      expect(client.autoInitEnabled, isTrue);
      expect(client.tokenRequests, 1);
      expect(find.byKey(const Key('copy-push-token')), findsOneWidget);

      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(tester.widget<Switch>(toggle).value, isFalse);
      expect(client.autoInitEnabled, isFalse);
      expect(client.tokenDeletions, 1);
      expect(find.byKey(const Key('copy-push-token')), findsNothing);
      client.foreground.add(_testMessage);
      client.opened.add(_testMessage);
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);
      expect(_header(tester), 'Settings');
    },
  );

  testWidgets('foreground push shows an alert and View opens Subscriptions', (
    tester,
  ) async {
    final client = _FakePushClient(autoInitEnabled: true, allowed: true);
    await _openApp(tester, client);
    expect(client.permissionRequests, 0);
    expect(client.tokenRequests, 1);
    client.foreground.add(_testMessage);
    await tester.pumpAndSettle();
    expect(find.text('Upcoming bill\nA payment is due soon.'), findsOneWidget);
    await tester.tap(find.text('View'));
    await tester.pumpAndSettle();
    expect(_header(tester), 'Subscriptions');
  });

  testWidgets('tapping a background notification opens Subscriptions', (
    tester,
  ) async {
    final client = _FakePushClient(autoInitEnabled: true, allowed: true);
    await _openApp(tester, client);
    expect(_header(tester), 'Home');
    client.opened.add(_testMessage);
    await tester.pumpAndSettle();
    expect(_header(tester), 'Subscriptions');
  });

  testWidgets('a notification launch waits until the user signs in', (
    tester,
  ) async {
    final auth = FakeAuthService();
    final client = _FakePushClient(
      autoInitEnabled: true,
      allowed: true,
      initialMessage: _testMessage,
    );
    await _openApp(tester, client, auth: auth);
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.byType(BottomNavigation), findsNothing);
    auth.emitUser(TestUser());
    await tester.pumpAndSettle();
    expect(_header(tester), 'Subscriptions');
  });
}
