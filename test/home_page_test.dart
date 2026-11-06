import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sub_vigil/data/subscription_repository.dart';
import 'package:sub_vigil/models/subscription.dart';
import 'package:sub_vigil/models/subscription_draft.dart';
import 'package:sub_vigil/pages/home_page.dart';
import 'package:sub_vigil/state/subscription_controller.dart';

void main() {
  testWidgets('Home displays subscription data from the shared controller', (
    tester,
  ) async {
    final repository = _HomeRepository();
    final controller = SubscriptionController(repository);

    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: HomePage(controller: controller))),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    repository.emit([
      Subscription(
        id: 'test-service-1',
        serviceName: 'Test Service',
        category: 'Software',
        amountMinor: 1799,
        currencyCode: 'USD',
        billingCycle: BillingCycle.monthly,
        nextPayment: DateTime.now().add(const Duration(days: 1)),
        trialEnds: null,
        reminderDays: 3,
        status: SubscriptionStatus.active,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ),
    ]);
    await tester.pump();

    expect(find.text('Test Service'), findsWidgets);
    expect(find.text(r'$17.99'), findsWidgets);
    expect(find.text('1 subscription'), findsOneWidget);

    controller.dispose();
    await repository.close();
  });
}

class _HomeRepository implements SubscriptionRepository {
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
