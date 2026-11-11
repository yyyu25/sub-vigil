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
    if (subscription.status != SubscriptionStatus.active) {
      return false;
    }

    final nextDate = nextPaymentOnOrAfter(subscription, start);

    return !nextDate.isAfter(end);
  }).toList();

  upcoming.sort((a, b) {
    final dateA = nextPaymentOnOrAfter(a, start);
    final dateB = nextPaymentOnOrAfter(b, start);
    return dateA.compareTo(dateB);
  });

  return upcoming;
}

DateTime nextPaymentOnOrAfter(Subscription subscription, DateTime today) {
  final anchor = subscription.nextPayment;
  final target = DateTime(today.year, today.month, today.day);
  final first = DateTime(anchor.year, anchor.month, anchor.day);

  if (!first.isBefore(target)) {
    return first;
  }

  switch (subscription.billingCycle) {
    case BillingCycle.weekly:
      final startUtc = DateTime.utc(first.year, first.month, first.day);
      final todayUtc = DateTime.utc(target.year, target.month, target.day);
      final elapsedDays = todayUtc.difference(startUtc).inDays;
      final weeks = (elapsedDays + 6) ~/ 7;

      return DateTime(first.year, first.month, first.day + weeks * 7);

    case BillingCycle.monthly:
      var months =
          (target.year - first.year) * 12 + (target.month - first.month);

      DateTime occurrence(int offset) {
        final monthStart = DateTime(first.year, first.month + offset, 1);
        final lastDay = DateTime(monthStart.year, monthStart.month + 1, 0).day;

        return DateTime(
          monthStart.year,
          monthStart.month,
          first.day > lastDay ? lastDay : first.day,
        );
      }

      var result = occurrence(months);
      if (result.isBefore(target)) {
        result = occurrence(++months);
      }
      return result;

    case BillingCycle.yearly:
      DateTime occurrence(int year) {
        final lastDay = DateTime(year, first.month + 1, 0).day;
        return DateTime(
          year,
          first.month,
          first.day > lastDay ? lastDay : first.day,
        );
      }

      var result = occurrence(target.year);
      if (result.isBefore(target)) {
        result = occurrence(target.year + 1);
      }
      return result;
  }
}
