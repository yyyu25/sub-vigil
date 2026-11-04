import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:sub_vigil/auth/auth_service.dart';
import 'package:sub_vigil/main.dart';
import 'package:sub_vigil/widgets/bottom_navigation.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'Android registration, session restoration, sign-out and sign-in',
    (tester) async {
      // A demo project cannot create users in the real Firebase project.
      final app = await Firebase.initializeApp(
        name: 'demo-subvigil-auth',
        options: const FirebaseOptions(
          apiKey: 'ADemoProjectApiKey000000000000000000000',
          appId: '1:1:android:1',
          messagingSenderId: '1',
          projectId: 'demo-subvigil-auth',
        ),
      );
      final auth = FirebaseAuth.instanceFor(app: app);
      await auth.useAuthEmulator('10.0.2.2', 9099);
      await auth.signOut();
      final service = FirebaseAuthService(auth: auth);
      final email =
          'android-${DateTime.now().microsecondsSinceEpoch}@example.com';
      const password = 'Test-password-123';
      final submit = find.byKey(const Key('auth-submit'));

      Future<void> waitFor(Finder finder) async {
        final deadline = DateTime.now().add(const Duration(seconds: 20));
        while (finder.evaluate().isEmpty && DateTime.now().isBefore(deadline)) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(finder, findsOneWidget);
        await tester.pumpAndSettle();
      }

      Future<void> credentials(String enteredPassword) async {
        await tester.enterText(find.byKey(const Key('auth-email')), email);
        await tester.enterText(
          find.byKey(const Key('auth-password')),
          enteredPassword,
        );
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
      }

      Future<void> signOut() async {
        await tester.tap(
          find.descendant(
            of: find.byType(BottomNavigation),
            matching: find.text('Settings'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(email), findsOneWidget);
        final button = find.byKey(const Key('sign-out'));
        await tester.ensureVisible(button);
        await tester.tap(button);
        await waitFor(find.text('Welcome back'));
        expect(auth.currentUser, isNull);
      }

      await tester.pumpWidget(MyApp(authService: service));
      await waitFor(find.text('Welcome back'));
      await tester.tap(find.byKey(const Key('auth-switch')));
      await tester.pumpAndSettle();
      await credentials(password);
      await tester.enterText(
        find.byKey(const Key('auth-confirmation')),
        password,
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await waitFor(find.byType(BottomNavigation));
      final uid = auth.currentUser!.uid;
      expect(auth.currentUser!.email, email);

      // Recreate app state: the SDK's existing session should reopen Home.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(MyApp(authService: service));
      await waitFor(find.byType(BottomNavigation));
      expect(auth.currentUser!.uid, uid);
      await signOut();

      await credentials('incorrect-password');
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await waitFor(find.text('The email or password is incorrect.'));
      expect(auth.currentUser, isNull);

      await credentials(password);
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await waitFor(find.byType(BottomNavigation));
      expect(auth.currentUser!.uid, uid);
      await signOut();
      await tester.pumpWidget(const SizedBox.shrink());
      await app.delete();
    },
  );
}
