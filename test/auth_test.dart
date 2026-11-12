import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sub_vigil/auth/auth_controller.dart';
import 'package:sub_vigil/main.dart';
import 'package:sub_vigil/startup/app_startup.dart';
import 'package:sub_vigil/pages/auth_page.dart';
import 'package:sub_vigil/widgets/ads_banner.dart';
import 'package:sub_vigil/widgets/bottom_navigation.dart';
import 'helpers/fake_auth_service.dart';

Future<void> openApp(
  WidgetTester tester,
  FakeAuthService auth, {
  bool withStartup = false,
}) async {
  tester.view.physicalSize = const Size(412, 892);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(auth.dispose);
  Widget createApp() => MyApp(authService: auth);
  await tester.pumpWidget(
    withStartup
        ? AppStartup(initialize: () async {}, createApp: createApp)
        : createApp(),
  );
  await tester.pumpAndSettle();
}

Future<void> enterCredentials(
  WidgetTester tester, {
  String email = 'person@example.com',
  String password = 'secret123',
}) async {
  await tester.enterText(find.byKey(const Key('auth-email')), email);
  await tester.enterText(find.byKey(const Key('auth-password')), password);
}

Future<void> openSettings(WidgetTester tester) async {
  await tester.tap(
    find.descendant(
      of: find.byType(BottomNavigation),
      matching: find.text('Settings'),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('animated startup reveals login for a signed-out user', (
    tester,
  ) async {
    await openApp(tester, FakeAuthService(), withStartup: true);
    expect(find.byKey(const ValueKey('startup-overlay')), findsNothing);
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.byType(BottomNavigation), findsNothing);
  });
  testWidgets('signed-out users cannot open private routes', (tester) async {
    await openApp(tester, FakeAuthService());
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.byType(BottomNavigation), findsNothing);
    expect(find.byType(AdsBanner), findsNothing);
    for (final path in [
      '/home',
      '/add-item',
      '/settings',
      '/subscriptions',
      '/subscription-details',
    ]) {
      GoRouter.of(tester.element(find.byType(AuthPage))).go(path);
      await tester.pumpAndSettle();
      expect(find.text('Welcome back'), findsOneWidget);
      expect(find.byType(BottomNavigation), findsNothing);
    }
  });

  testWidgets('waits for session restoration before showing private content', (
    tester,
  ) async {
    final auth = FakeAuthService(emitInitial: false);
    addTearDown(auth.dispose);
    await tester.pumpWidget(MyApp(authService: auth));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(BottomNavigation), findsNothing);
    auth.emitUser(null);
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('validates sign-in and displays safe server errors', (
    tester,
  ) async {
    final auth = FakeAuthService();
    await openApp(tester, auth);
    await tester.tap(find.byKey(const Key('auth-submit')));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(find.text('Enter your password.'), findsOneWidget);
    expect(auth.signInCalls, 0);
    await enterCredentials(tester);
    auth.nextError = FirebaseAuthException(code: 'invalid-credential');
    await tester.tap(find.byKey(const Key('auth-submit')));
    await tester.pumpAndSettle();
    expect(find.text('The email or password is incorrect.'), findsOneWidget);
    expect(find.byType(BottomNavigation), findsNothing);
    await tester.tap(find.byKey(const Key('auth-submit')));
    await tester.pumpAndSettle();
    expect(find.byType(BottomNavigation), findsOneWidget);
  });

  testWidgets(
    'registration validates passwords and signs in through the auth stream',
    (tester) async {
      final auth = FakeAuthService();
      await openApp(tester, auth);
      await tester.tap(find.byKey(const Key('auth-switch')));
      await tester.pumpAndSettle();
      expect(find.text('Create your account'), findsOneWidget);
      await enterCredentials(tester, password: 'short');
      await tester.enterText(
        find.byKey(const Key('auth-confirmation')),
        'different',
      );
      await tester.tap(find.byKey(const Key('auth-submit')));
      await tester.pumpAndSettle();
      expect(find.text('Use at least 6 characters.'), findsOneWidget);
      expect(find.text('Passwords do not match.'), findsOneWidget);
      expect(auth.registerCalls, 0);
      await enterCredentials(tester, password: ' secret123 ');
      await tester.enterText(
        find.byKey(const Key('auth-confirmation')),
        ' secret123 ',
      );
      auth.nextError = FirebaseAuthException(code: 'email-already-in-use');
      await tester.tap(find.byKey(const Key('auth-submit')));
      await tester.pumpAndSettle();
      expect(
        find.text('An account already uses this email. Sign in instead.'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('auth-submit')));
      await tester.pumpAndSettle();
      expect(find.byType(BottomNavigation), findsOneWidget);
      expect(auth.lastPassword, ' secret123 ');
      await openSettings(tester);
      expect(find.text('person@example.com'), findsOneWidget);
    },
  );

  testWidgets('prevents duplicate sign-ins while the request is pending', (
    tester,
  ) async {
    final auth = FakeAuthService()..pending = Completer<void>();
    await openApp(tester, auth);
    await enterCredentials(tester);
    await tester.tap(find.byKey(const Key('auth-submit')));
    await tester.pump();
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('auth-submit')))
          .onPressed,
      isNull,
    );
    expect(auth.signInCalls, 1);
    auth.pending!.complete();
    await tester.pumpAndSettle();
    expect(find.byType(BottomNavigation), findsOneWidget);
  });

  testWidgets('sign-out clears preferences and redirects back to sign-in', (
    tester,
  ) async {
    final auth = FakeAuthService.signedIn();
    await openApp(tester, auth);
    await openSettings(tester);
    await tester.tap(find.text('Explore Pro'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Preview Pro - no charge'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.byType(AdsBanner), findsNothing);
    final signOut = find.byKey(const Key('sign-out'));
    await tester.ensureVisible(signOut);
    await tester.tap(signOut);
    await tester.pumpAndSettle();
    expect(auth.signOutCalls, 1);
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('test@example.com'), findsNothing);
    await enterCredentials(tester, email: 'second@example.com');
    await tester.tap(find.byKey(const Key('auth-submit')));
    await tester.pumpAndSettle();
    expect(find.byType(AdsBanner), findsOneWidget);
    expect(find.text('FREE'), findsOneWidget);
    await openSettings(tester);
    expect(find.text('second@example.com'), findsOneWidget);
    expect(find.text('test@example.com'), findsNothing);
  });

  testWidgets('auth loss dismisses a private modal before showing sign-in', (
    tester,
  ) async {
    final auth = FakeAuthService.signedIn();
    await openApp(tester, auth);
    await openSettings(tester);
    await tester.tap(find.text('Explore Pro'));
    await tester.pumpAndSettle();
    expect(find.text('Go ad-free'), findsOneWidget);
    auth.emitUser(null);
    await tester.pumpAndSettle();
    expect(find.text('Go ad-free'), findsNothing);
    expect(find.text('Welcome back'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test(
    'controller exposes UID, preserves password, and survives disposal during a request',
    () async {
      final service = FakeAuthService();
      final auth = AuthController(service);
      await Future<void>.delayed(Duration.zero);
      expect(auth.initialized, isTrue);
      expect(auth.uid, isNull);
      await auth.signIn(' person@example.com ', ' secret ');
      await Future<void>.delayed(Duration.zero);
      expect(auth.uid, 'test-user');
      expect(service.lastEmail, 'person@example.com');
      expect(service.lastPassword, ' secret ');
      service.pending = Completer<void>();
      final pending = auth.signOut();
      auth.dispose();
      service.pending!.complete();
      expect(await pending, isTrue);
      await service.dispose();
    },
  );
}
