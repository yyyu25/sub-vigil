import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sub_vigil/main.dart';
import 'package:sub_vigil/data/subscription_repository.dart';
import 'package:sub_vigil/models/subscription.dart';
import 'package:sub_vigil/models/subscription_draft.dart';
import 'package:sub_vigil/pages/add_item_page.dart';
import 'package:sub_vigil/widgets/ads_banner.dart';
import 'package:sub_vigil/widgets/app_scaffold.dart';
import 'package:sub_vigil/widgets/bottom_navigation.dart';
import 'package:sub_vigil/widgets/header.dart';
import 'helpers/fake_auth_service.dart';

void phoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(412, 892);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> pumpForm(
  WidgetTester tester, {
  Future<void> Function(SubscriptionDraft)? onSaved,
  bool isPro = false,
}) async {
  phoneSize(tester);
  await tester.pumpWidget(
    MaterialApp(
      home: AppScaffold(
        title: 'Add item',
        subtitle: 'A few details now. Fewer surprises later.',
        selectedIndex: 2,
        onDestinationSelected: (_) {},
        isPro: isPro,
        child: AddItemPage(onSaved: onSaved),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the Add Item route saves through the shared repository', (
    tester,
  ) async {
    phoneSize(tester);
    final auth = FakeAuthService.signedIn();
    final repository = _AddItemRepository();
    addTearDown(auth.dispose);
    addTearDown(repository.dispose);

    await tester.pumpWidget(
      MyApp(
        authService: auth,
        subscriptionRepositoryBuilder: (_) => repository,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(BottomNavigation),
        matching: find.text('Add item'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('service-name')), 'Netflix');
    await tester.tap(find.text('Choose a category'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Entertainment'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('billing-amount')), '17.99');

    await tester.tap(find.text('Save subscription'));
    await tester.pumpAndSettle();

    expect(repository.addedDraft?.serviceName, 'Netflix');
    expect(repository.addedDraft?.amountMinor, 1799);
    expect(find.text('Subscription preview'), findsOneWidget);
  });

  testWidgets('all four tabs navigate and show the correct header', (
    tester,
  ) async {
    phoneSize(tester);
    final auth = FakeAuthService.signedIn();
    addTearDown(auth.dispose);
    await tester.pumpWidget(MyApp(authService: auth));
    await tester.pumpAndSettle();
    expect(tester.widget<Header>(find.byType(Header)).title, 'Home');
    for (final title in ['Add item', 'Settings', 'Subscriptions', 'Home']) {
      await tester.tap(
        find.descendant(
          of: find.byType(BottomNavigation),
          matching: find.text(title),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.widget<Header>(find.byType(Header)).title, title);
      expect(find.byType(AdsBanner), findsOneWidget);
      if (title == 'Add item') {
        await tester.tap(find.text('Choose a category'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Other'));
        await tester.pumpAndSettle();
        expect(tester.widget<Header>(find.byType(Header)).title, 'Add item');
        expect(find.text('Other'), findsOneWidget);
        expect(find.text('USD'), findsOneWidget);
      }
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty and invalid values cannot produce a saved draft', (
    tester,
  ) async {
    var saves = 0;
    await pumpForm(tester, onSaved: (_) async => saves++);
    await tester.tap(find.text('Save subscription'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a service name.'), findsOneWidget);
    expect(find.text('Choose a category.'), findsOneWidget);
    for (final amount in ['abc', '-1', '0', 'NaN', 'Infinity']) {
      await tester.enterText(find.byKey(const Key('billing-amount')), amount);
      await tester.tap(find.text('Save subscription'));
      await tester.pumpAndSettle();
      expect(find.text('Enter an amount greater than 0.'), findsOneWidget);
    }
    expect(saves, 0);
    await tester.enterText(find.byKey(const Key('billing-amount')), '14.999');
    await tester.tap(find.text('Save subscription'));
    await tester.pumpAndSettle();
    expect(find.text('Use up to 2 decimal places.'), findsOneWidget);
    expect(find.text('Subscription added'), findsNothing);
  });

  testWidgets('save uses the entered category, amount and billing cycle', (
    tester,
  ) async {
    SubscriptionDraft? saved;
    await pumpForm(tester, onSaved: (draft) async => saved = draft);
    await tester.enterText(
      find.byKey(const Key('service-name')),
      'Amazon Fresh',
    );
    await tester.tap(find.text('Choose a category'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Food & groceries'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('billing-amount')), '14.99');
    await tester.ensureVisible(find.text('Yearly'));
    await tester.tap(find.text('Yearly'));
    await tester.tap(find.text('Save subscription'));
    await tester.pumpAndSettle();
    expect(saved?.serviceName, 'Amazon Fresh');
    expect(saved?.category, 'Food & groceries');
    expect(saved?.amountMinor, 1499);
    expect(saved?.billingCycle, BillingCycle.yearly);
    expect(saved?.trialEnds, isNull);
    expect(saved?.reminderDays, 3);
    expect(find.text('Subscription preview'), findsOneWidget);
    expect(find.textContaining('USD 14.99 / year'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('Subscription preview'), findsNothing);
  });

  testWidgets('waits for storage before showing the success preview', (
    tester,
  ) async {
    final saveCompleter = Completer<void>();
    await pumpForm(tester, onSaved: (_) => saveCompleter.future);
    await tester.enterText(find.byKey(const Key('service-name')), 'Netflix');
    await tester.tap(find.text('Choose a category'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Entertainment'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('billing-amount')), '17.99');

    await tester.tap(find.text('Save subscription'));
    await tester.pump();

    expect(find.text('Saving…'), findsOneWidget);
    expect(find.text('Subscription preview'), findsNothing);

    saveCompleter.complete();
    await tester.pumpAndSettle();

    expect(find.text('Subscription preview'), findsOneWidget);
  });

  testWidgets('storage failure shows an error instead of success', (
    tester,
  ) async {
    await pumpForm(
      tester,
      onSaved: (_) async => throw StateError('Firestore unavailable'),
    );
    await tester.enterText(find.byKey(const Key('service-name')), 'Netflix');
    await tester.tap(find.text('Choose a category'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Entertainment'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('billing-amount')), '17.99');

    await tester.tap(find.text('Save subscription'));
    await tester.pumpAndSettle();

    expect(find.text('Subscription preview'), findsNothing);
    expect(find.text('Could not save. Please try again.'), findsOneWidget);
  });

  testWidgets('trial, date and reminder controls update the form', (
    tester,
  ) async {
    await pumpForm(tester);
    await tester.ensureVisible(find.byKey(const Key('free-trial')));
    await tester.tap(find.byKey(const Key('free-trial')));
    await tester.pumpAndSettle();
    expect(find.text('Trial ends'), findsOneWidget);
    final dateField = find.byKey(const Key('next-payment-date'));
    await tester.ensureVisible(dateField);
    await tester.tap(dateField);
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Remind me'));
    await tester.tap(find.text('Remind me'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('15 days'));
    await tester.tap(find.text('Save reminder'));
    await tester.pumpAndSettle();
    expect(find.text('15 days'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'voice preview fills only the reviewed name and can be dismissed',
    (tester) async {
      await pumpForm(tester);
      await tester.tap(find.byTooltip('Voice input'));
      await tester.pumpAndSettle();
      expect(find.textContaining('no audio is recorded'), findsOneWidget);
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.text('Listening…'), findsOneWidget);
      await tester.tap(find.text('Finish'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'Netflix');
      await tester.tap(find.text('Use this name'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextFormField>(find.byKey(const Key('service-name')))
            .controller!
            .text,
        'Netflix',
      );
      expect(
        tester
            .widget<TextFormField>(find.byKey(const Key('billing-amount')))
            .controller!
            .text,
        isEmpty,
      );
      await tester.tap(find.byTooltip('Voice input'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Dismiss'));
      await tester.pumpAndSettle();
      expect(find.text('Add a name with your voice'), findsNothing);
    },
  );

  testWidgets(
    'only the form scrolls and keyboard does not overflow the layout',
    (tester) async {
      await pumpForm(tester);
      final header = tester.getTopLeft(find.byType(Header));
      final ad = tester.getTopLeft(find.byType(AdsBanner));
      final nav = tester.getTopLeft(find.byType(BottomNavigation));
      final save = tester.getTopLeft(find.text('Save subscription'));
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -500),
      );
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.byType(Header)), header);
      expect(tester.getTopLeft(find.byType(AdsBanner)), ad);
      expect(tester.getTopLeft(find.byType(BottomNavigation)), nav);
      expect(tester.getTopLeft(find.text('Save subscription')), save);
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Save subscription').hitTestable(), findsOneWidget);
    },
  );

  testWidgets('Pro layout removes the ad and reclaims its space', (
    tester,
  ) async {
    await pumpForm(tester, isPro: true);
    expect(find.byType(AdsBanner), findsNothing);
    expect(find.text('PRO'), findsOneWidget);
    expect(find.text('Save subscription'), findsOneWidget);
  });
}

class _AddItemRepository implements SubscriptionRepository {
  final _subscriptions = StreamController<List<Subscription>>.broadcast();
  SubscriptionDraft? addedDraft;

  _AddItemRepository() {
    _subscriptions.add(const []);
  }

  @override
  Stream<List<Subscription>> watchSubscriptions() =>
      _subscriptions.stream.startWith(const []);

  @override
  Future<Subscription> addSubscription(SubscriptionDraft draft) async {
    addedDraft = draft;
    final now = DateTime(2026, 11, 4);
    return Subscription.fromDraft(
      id: 'saved-subscription',
      draft: draft,
      createdAt: now,
      updatedAt: now,
    );
  }

  @override
  Future<void> updateSubscription(Subscription subscription) async {}

  @override
  Future<void> deleteSubscription(String subscriptionId) async {}

  Future<void> dispose() => _subscriptions.close();
}

extension<T> on Stream<T> {
  Stream<T> startWith(T value) async* {
    yield value;
    yield* this;
  }
}
