import 'package:sub_vigil/models/subscription.dart';
import 'package:sub_vigil/models/subscription_draft.dart';

Map<String, double> monthlyTotalsByCurrency(
  Iterable<Subscription> subscriptions,
) {
  final totals = <String, double>{};

  for (final subscription in subscriptions) {
    if (subscription.status != SubscriptionStatus.active) continue;

    final monthlyAmount = switch (subscription.billingCycle) {
      BillingCycle.weekly => subscription.amountMinor * 52 / 12,
      BillingCycle.monthly => subscription.amountMinor.toDouble(),
      BillingCycle.yearly => subscription.amountMinor / 12,
    };

    totals.update(
      subscription.currencyCode,
      (current) => current + monthlyAmount,
      ifAbsent: () => monthlyAmount,
    );
  }

  return Map.unmodifiable(totals);
}

List<Subscription> upcomingSubscriptions(
  Iterable<Subscription> subscriptions, {
  required DateTime today,
  int days = 30,
}) {
  final start = DateTime(today.year, today.month, today.day);
  final end = start.add(Duration(days: days));
  final upcoming = subscriptions.where((subscription) {
    if (subscription.status != SubscriptionStatus.active) return false;

    final payment = DateTime(
      subscription.nextPayment.year,
      subscription.nextPayment.month,
      subscription.nextPayment.day,
    );

    return !payment.isBefore(start) && !payment.isAfter(end);
  }).toList();

  upcoming.sort((first, second) {
    final dateComparison = first.nextPayment.compareTo(second.nextPayment);
    if (dateComparison != 0) return dateComparison;

    final nameComparison = first.serviceName.toLowerCase().compareTo(
      second.serviceName.toLowerCase(),
    );
    if (nameComparison != 0) return nameComparison;

    return first.id.compareTo(second.id);
  });

  return List.unmodifiable(upcoming);
}
