enum BillingCycle {
  weekly('Weekly', 'week'),
  monthly('Monthly', 'month'),
  yearly('Yearly', 'year');

  final String label;
  final String period;

  const BillingCycle(this.label, this.period);
}

enum SubscriptionStatus { active, paused }

// Information collected before saving a subscription.
class SubscriptionDraft {
  final String serviceName;
  final String category;

  // Money stored in cents. For example, $16.99 is stored as 1699.
  final int amountMinor;

  // The first version of SubVigil supports USD only.
  final String currencyCode;

  final BillingCycle billingCycle;
  final DateTime nextPayment;
  final DateTime? trialEnds;
  final int reminderDays;
  final SubscriptionStatus status;

  const SubscriptionDraft({
    required this.serviceName,
    required this.category,
    required this.amountMinor,
    this.currencyCode = 'USD',
    required this.billingCycle,
    required this.nextPayment,
    required this.trialEnds,
    required this.reminderDays,
    this.status = SubscriptionStatus.active,
  });
}
