import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sub_vigil/data/subscription_repository.dart';
import 'package:sub_vigil/models/subscription.dart';
import 'package:sub_vigil/models/subscription_draft.dart';
import 'package:sub_vigil/pages/subscriptions_page.dart';
import 'package:sub_vigil/state/subscription_controller.dart';

void main() {
  testWidgets('Subscriptions displays and searches shared data', (
    tester,
  ) async {
    final repository = _SubscriptionsRepository();
    final controller = SubscriptionController(repository);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: SubscriptionsPage(controller: controller)),
      ),
    );

    repository.emit([
      _subscription('Netflix', 'Entertainment', 1799),
      _subscription('Figma', 'Software', 1500),
    ]);
    await tester.pump();

    expect(find.text('2 subscriptions'), findsOneWidget);
    expect(find.text('Netflix'), findsOneWidget);
    expect(find.text('Figma'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'fig');
    await tester.pump();

    expect(find.text('Netflix'), findsNothing);
    expect(find.text('Figma'), findsOneWidget);

    controller.dispose();
    await repository.close();
  });
}

Subscription _subscription(String name, String category, int amountMinor) {
  return Subscription(
    id: name.toLowerCase(),
    serviceName: name,
    category: category,
    amountMinor: amountMinor,
    currencyCode: 'USD',
    billingCycle: BillingCycle.monthly,
    nextPayment: DateTime.now().add(const Duration(days: 5)),
    trialEnds: null,
    reminderDays: 3,
    status: SubscriptionStatus.active,
    createdAt: DateTime.now(),
    updatedAt: DateTime.now(),
  );
}

class _SubscriptionsRepository implements SubscriptionRepository {
  final _controller = StreamController<List<Subscription>>.broadcast();

  void emit(List<Subscription> subscriptions) {
    _controller.add(subscriptions);
  }

  Future<void> close() => _controller.close();

  @override
  Stream<List<Subscription>> watchSubscriptions() => _controller.stream;

  @override
  Future<Subscription> addSubscription(SubscriptionDraft draft) {
    throw UnimplementedError();
  }

  @override
  Future<void> updateSubscription(Subscription subscription) {
    throw UnimplementedError();
  }

  @override
  Future<void> deleteSubscription(String subscriptionId) {
    throw UnimplementedError();
  }
}
