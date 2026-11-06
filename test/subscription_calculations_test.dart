import 'package:flutter_test/flutter_test.dart';
import 'package:sub_vigil/models/subscription.dart';
import 'package:sub_vigil/models/subscription_draft.dart';
import 'package:sub_vigil/models/subscription_calculations.dart';

void main() {
  test('calculates monthly estimates and excludes paused subscriptions', () {
    final subscriptions = [
      _subscription(
        id: 'weekly',
        amountMinor: 1000,
        billingCycle: BillingCycle.weekly,
      ),
      _subscription(
        id: 'monthly',
        amountMinor: 1299,
        billingCycle: BillingCycle.monthly,
      ),
      _subscription(
        id: 'yearly',
        amountMinor: 12000,
        billingCycle: BillingCycle.yearly,
      ),
      _subscription(
        id: 'paused',
        amountMinor: 5000,
        billingCycle: BillingCycle.monthly,
        status: SubscriptionStatus.paused,
      ),
    ];

    final totals = monthlyTotalsByCurrency(subscriptions);

    expect(totals.keys, ['USD']);
    expect(totals['USD'], closeTo(6632.33, 0.01));
  });

  test('returns active subscriptions due in the next 30 days', () {
    final subscriptions = [
      _subscription(
        id: 'today',
        nextPayment: DateTime(2026, 11, 4, 18),
      ),
      _subscription(
        id: 'day-30',
        nextPayment: DateTime(2026, 12, 4),
      ),
      _subscription(
        id: 'day-31',
        nextPayment: DateTime(2026, 12, 5),
      ),
      _subscription(
        id: 'paused',
        nextPayment: DateTime(2026, 11, 5),
        status: SubscriptionStatus.paused,
      ),
    ];

    final upcoming = upcomingSubscriptions(
      subscriptions,
      today: DateTime(2026, 11, 4, 9),
    );

    expect(upcoming.map((item) => item.id), ['today', 'day-30']);
  });
}

Subscription _subscription({
  required String id,
  int amountMinor = 1000,
  BillingCycle billingCycle = BillingCycle.monthly,
  DateTime? nextPayment,
  SubscriptionStatus status = SubscriptionStatus.active,
}) {
  return Subscription(
    id: id,
    serviceName: id,
    category: 'Test',
    amountMinor: amountMinor,
    currencyCode: 'USD',
    billingCycle: billingCycle,
    nextPayment: nextPayment ?? DateTime(2026, 11, 10),
    trialEnds: null,
    reminderDays: 3,
    status: status,
    createdAt: DateTime(2026, 11, 1),
    updatedAt: DateTime(2026, 11, 1),
  );
}
