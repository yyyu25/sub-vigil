import 'package:flutter_test/flutter_test.dart';
import 'package:sub_vigil/models/subscription.dart';
import 'package:sub_vigil/models/subscription_draft.dart';

void main() {
  test('stores a saved subscription with its Firebase information', () {
    final subscription = Subscription(
      id: 'subscription-1',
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

    expect(subscription.id, 'subscription-1');
    expect(subscription.amountMinor, 1799);
    expect(subscription.currencyCode, 'USD');
    expect(subscription.status, SubscriptionStatus.active);
  });

  test('creates a saved subscription from a draft', () {
    final draft = SubscriptionDraft(
      serviceName: 'Spotify',
      category: 'Music',
      amountMinor: 1199,
      billingCycle: BillingCycle.monthly,
      nextPayment: DateTime(2026, 11, 24),
      trialEnds: null,
      reminderDays: 3,
    );

    final createdAt = DateTime(2026, 11, 4, 10);
    final updatedAt = DateTime(2026, 11, 4, 10);

    final subscription = Subscription.fromDraft(
      id: 'spotify-1',
      draft: draft,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );

    expect(subscription.id, 'spotify-1');
    expect(subscription.serviceName, 'Spotify');
    expect(subscription.category, 'Music');
    expect(subscription.amountMinor, 1199);
    expect(subscription.currencyCode, 'USD');
    expect(subscription.billingCycle, BillingCycle.monthly);
    expect(subscription.nextPayment, DateTime(2026, 11, 24));
    expect(subscription.trialEnds, isNull);
    expect(subscription.reminderDays, 3);
    expect(subscription.status, SubscriptionStatus.active);
    expect(subscription.createdAt, createdAt);
    expect(subscription.updatedAt, updatedAt);
  });
}
