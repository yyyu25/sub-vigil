import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sub_vigil/main.dart';
import 'package:sub_vigil/data/firestore_subscription_repository.dart';
import 'package:sub_vigil/data/reminder_defaults_repository.dart';
import 'package:sub_vigil/models/app_settings.dart';
import 'package:sub_vigil/models/reminder_defaults.dart';
import 'package:sub_vigil/pages/settings_page.dart';
import 'package:sub_vigil/widgets/ads_banner.dart';
import 'package:sub_vigil/widgets/bottom_navigation.dart';
import 'package:sub_vigil/widgets/header.dart';
import 'helpers/fake_auth_service.dart';

Future<void> openApp(
  WidgetTester tester, {
  Size size = const Size(412, 892),
  FakeFirebaseFirestore? database,
  ReminderDefaultsRepository? reminderRepository,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final auth = FakeAuthService.signedIn();
  addTearDown(auth.dispose);
  final firestore = database ?? FakeFirebaseFirestore();
  await tester.pumpWidget(
    MyApp(
      authService: auth,
      reminderRepository:
          reminderRepository ??
          FirestoreReminderDefaultsRepository(firestore: firestore),
      subscriptionRepositoryBuilder: (uid) =>
          FirestoreSubscriptionRepository(firestore: firestore, uid: uid),
    ),
  );
  await tester.pumpAndSettle();
  await openTab(tester, 'Settings');
}

Future<void> openTab(WidgetTester tester, String title) async {
  await tester.tap(
    find.descendant(
      of: find.byType(BottomNavigation),
      matching: find.text(title),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> openRow(WidgetTester tester, String key) async {
  final row = find.byKey(Key(key));
  await tester.ensureVisible(row);
  await tester.tap(row);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'notification preference survives tab changes and appears in Add Item',
    (tester) async {
      await openApp(tester);
      final toggle = find.byKey(const Key('notifications-switch'));
      await tester.ensureVisible(toggle);
      expect(tester.widget<Switch>(toggle).value, isTrue);
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      await openTab(tester, 'Home');
      await openTab(tester, 'Settings');
      expect(tester.widget<Switch>(toggle).value, isFalse);
      await openTab(tester, 'Add item');
      expect(
        find.text('Push notifications are off on this device.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'saved reminder defaults survive recreating the app and apply to new forms',
    (tester) async {
      final firestore = FakeFirebaseFirestore();
      await openApp(tester, database: firestore);
      await openRow(tester, 'reminder-defaults-row');
      await tester.tap(find.text('30 days'));
      await tester.tap(find.byTooltip('Dismiss'));
      await tester.pumpAndSettle();
      expect(find.text('30 days'), findsNothing);
      await openRow(tester, 'reminder-defaults-row');
      expect(
        tester
            .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, '3 days'))
            .selected,
        isTrue,
      );
      await tester.tap(find.text('7 days'));
      await tester.tap(find.byKey(const Key('reminder-time')));
      await tester.pumpAndSettle();
      final fields = find.descendant(
        of: find.byType(TimePickerDialog),
        matching: find.byType(TextField),
      );
      await tester.enterText(fields.at(0), '10');
      await tester.enterText(fields.at(1), '30');
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Reminder time · 10:30'), findsOneWidget);
      await tester.tap(find.text('Save reminder defaults'));
      await tester.pumpAndSettle();
      expect(find.text('Reminder defaults saved.'), findsOneWidget);
      final saved = await firestore
          .doc('users/test-user/settings/preferences')
          .get();
      expect(saved.data(), {'reminderDays': 7, 'reminderMinutes': 630});

      await tester.pumpWidget(const SizedBox.shrink());
      await openApp(tester, database: firestore);
      expect(find.text('7 days'), findsOneWidget);
      await openRow(tester, 'reminder-defaults-row');
      expect(find.textContaining('Reminder time · 10:30'), findsOneWidget);
      await tester.tap(find.byTooltip('Dismiss'));
      await tester.pumpAndSettle();
      await openTab(tester, 'Add item');
      await tester.ensureVisible(find.text('Remind me'));
      expect(find.text('7 days'), findsOneWidget);
    },
  );

  testWidgets('failed reminder loads and saves can be retried', (tester) async {
    final repository = _RetryReminderRepository();
    await openApp(tester, reminderRepository: repository);
    expect(
      find.textContaining('Could not load reminder defaults'),
      findsOneWidget,
    );
    await openRow(tester, 'reminder-defaults-row');
    expect(find.text('3 days'), findsOneWidget);
    await openRow(tester, 'reminder-defaults-row');
    await tester.tap(find.text('15 days'));
    await tester.tap(find.text('Save reminder defaults'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Could not save reminder defaults'),
      findsOneWidget,
    );
    expect(find.text('Reminder defaults saved.'), findsNothing);
    expect(repository.saved, isNull);
    expect(
      tester
          .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, '15 days'))
          .selected,
      isTrue,
    );

    await tester.ensureVisible(find.text('Save reminder defaults'));
    await tester.tap(find.text('Save reminder defaults'));
    await tester.pumpAndSettle();
    expect(find.text('Reminder defaults saved.'), findsOneWidget);
    expect(repository.saved?.days, 15);
  });

  testWidgets(
    'voice preference disables and re-enables the Add Item microphone',
    (tester) async {
      await openApp(tester);
      await openRow(tester, 'voice-privacy-row');
      await tester.tap(find.byKey(const Key('voice-input-switch')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      await openTab(tester, 'Add item');
      final microphone = find.widgetWithIcon(IconButton, Icons.mic);
      expect(tester.widget<IconButton>(microphone).onPressed, isNull);
      expect(find.textContaining('Voice input is off'), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('service-name')),
        'Amazon Fresh',
      );
      expect(find.text('Amazon Fresh'), findsOneWidget);
      await openTab(tester, 'Settings');
      await openRow(tester, 'voice-privacy-row');
      await tester.tap(find.byKey(const Key('voice-input-switch')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      await openTab(tester, 'Add item');
      expect(tester.widget<IconButton>(microphone).onPressed, isNotNull);
    },
  );

  testWidgets('Pro preview removes ads on every tab and can return to Free', (
    tester,
  ) async {
    await openApp(tester);
    await tester.tap(find.text('Explore Pro'));
    await tester.pumpAndSettle();
    expect(
      find.text('UI preview only. No payment will be made.'),
      findsOneWidget,
    );
    expect(find.text(r'$4.99'), findsOneWidget);
    await tester.tap(find.text('Preview Pro - no charge'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    for (final tab in ['Home', 'Add item', 'Subscriptions', 'Settings']) {
      await openTab(tester, tab);
      expect(find.byType(AdsBanner), findsNothing);
      expect(find.text('PRO'), findsOneWidget);
    }
    await tester.ensureVisible(find.text('Back to Free preview'));
    await tester.tap(find.text('Back to Free preview'));
    await tester.pumpAndSettle();
    expect(find.byType(AdsBanner), findsOneWidget);
    expect(find.text('FREE'), findsOneWidget);
  });

  testWidgets(
    'restoration is explicit about being a preview and never unlocks Pro',
    (tester) async {
      await openApp(tester);
      await openRow(tester, 'restore-purchase-row');
      expect(find.text('Purchase restoration preview'), findsOneWidget);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Explore Pro'));
      await tester.tap(find.text('Explore Pro'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Restore purchase'));
      await tester.pumpAndSettle();
      expect(find.text('Purchase restoration preview'), findsOneWidget);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.text('FREE'), findsOneWidget);
      expect(find.byType(AdsBanner), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('currency sheet and both language choices work across tabs', (
    tester,
  ) async {
    await openApp(tester);
    await openRow(tester, 'currency-row');
    await tester.tap(find.text('USD · US Dollar'));
    await tester.pumpAndSettle();
    await openRow(tester, 'language-row');
    await tester.tap(find.text('Follow device language'));
    await tester.pumpAndSettle();
    await openTab(tester, 'Home');
    await openTab(tester, 'Settings');
    expect(find.text('Device'), findsOneWidget);
    await openRow(tester, 'language-row');
    await tester.tap(find.widgetWithText(FilledButton, 'English'));
    await tester.pumpAndSettle();
    expect(find.text('Device'), findsNothing);
    expect(find.text('English'), findsOneWidget);
  });

  testWidgets('Settings body scrolls while shared regions remain fixed', (
    tester,
  ) async {
    await openApp(tester);
    final header = tester.getTopLeft(find.byType(Header));
    final ad = tester.getTopLeft(find.byType(AdsBanner));
    final nav = tester.getTopLeft(find.byType(BottomNavigation));
    await tester.drag(
      find.byKey(const Key('settings-scroll')),
      const Offset(0, -700),
    );
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.byType(Header)), header);
    expect(tester.getTopLeft(find.byType(AdsBanner)), ad);
    expect(tester.getTopLeft(find.byType(BottomNavigation)), nav);
    await openRow(tester, 'help-row');
    expect(find.text('A little help getting started'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(tester.widget<Header>(find.byType(Header)).title, 'Settings');
  });

  testWidgets('Settings content fits a narrow viewport without overflow', (
    tester,
  ) async {
    // Isolate the new content from pre-existing Home/header constraints.
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final settings = AppSettings();
    addTearDown(settings.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: SettingsPage(settings: settings)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('help-row')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('help-row')).hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _RetryReminderRepository implements ReminderDefaultsRepository {
  int _loads = 0;
  int _saves = 0;
  ReminderDefaults? saved;

  @override
  Future<ReminderDefaults?> load(String uid) async {
    if (++_loads == 1) throw StateError('Unavailable');
    return saved;
  }

  @override
  Future<void> save(String uid, ReminderDefaults defaults) async {
    if (++_saves == 1) throw StateError('Unavailable');
    saved = defaults;
  }
}
