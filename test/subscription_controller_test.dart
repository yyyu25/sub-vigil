import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:sub_vigil/data/subscription_repository.dart';
import 'package:sub_vigil/models/subscription.dart';
import 'package:sub_vigil/models/subscription_draft.dart';
import 'package:sub_vigil/state/subscription_controller.dart';

void main() {
  test('publishes subscription lists from the repository', () async {
    final repository = _FakeSubscriptionRepository();
    final controller = SubscriptionController(repository);
    final subscription = Subscription(
      id: 'netflix-1',
      serviceName: 'Netflix',
      category: 'Entertainment',
      amountMinor: 1799,
      currencyCode: 'USD',
      billingCycle: BillingCycle.monthly,
      nextPayment: DateTime(2026, 11, 6),
      trialEnds: null,
      reminderDays: 3,
      status: SubscriptionStatus.active,
      createdAt: DateTime(2026, 11, 4),
      updatedAt: DateTime(2026, 11, 4),
    );

    expect(controller.isLoading, isTrue);

    repository.emit([subscription]);
    await Future<void>.delayed(Duration.zero);

    expect(controller.isLoading, isFalse);
    expect(controller.error, isNull);
    expect(controller.subscriptions, [subscription]);

    controller.dispose();
    await repository.close();
  });

  test('delegates add update and delete actions to the repository', () async {
    final repository = _FakeSubscriptionRepository();
    final controller = SubscriptionController(repository);
    final draft = SubscriptionDraft(
      serviceName: 'Spotify',
      category: 'Music',
      amountMinor: 1199,
      billingCycle: BillingCycle.monthly,
      nextPayment: DateTime(2026, 11, 24),
      trialEnds: null,
      reminderDays: 3,
    );
    final subscription = Subscription.fromDraft(
      id: 'spotify-1',
      draft: draft,
      createdAt: DateTime(2026, 11, 4),
      updatedAt: DateTime(2026, 11, 4),
    );
    repository.addResult = subscription;

    final saved = await controller.addSubscription(draft);
    await controller.updateSubscription(subscription);
    await controller.deleteSubscription(subscription.id);

    expect(saved, subscription);
    expect(repository.addedDraft, draft);
    expect(repository.updatedSubscription, subscription);
    expect(repository.deletedId, subscription.id);

    controller.dispose();
    await repository.close();
  });
}

class _FakeSubscriptionRepository implements SubscriptionRepository {
  final _controller = StreamController<List<Subscription>>.broadcast();
  Subscription? addResult;
  SubscriptionDraft? addedDraft;
  Subscription? updatedSubscription;
  String? deletedId;

  void emit(List<Subscription> subscriptions) {
    _controller.add(subscriptions);
  }

  Future<void> close() => _controller.close();

  @override
  Stream<List<Subscription>> watchSubscriptions() => _controller.stream;

  @override
  Future<Subscription> addSubscription(SubscriptionDraft draft) async {
    addedDraft = draft;
    return addResult!;
  }

  @override
  Future<void> updateSubscription(Subscription subscription) async {
    updatedSubscription = subscription;
  }

  @override
  Future<void> deleteSubscription(String subscriptionId) async {
    deletedId = subscriptionId;
  }
}
