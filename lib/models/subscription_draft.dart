enum BillingCycle {
  weekly('Weekly', 'week'),
  monthly('Monthly', 'month'),
  yearly('Yearly', 'year');

  final String label;
  final String period;
  const BillingCycle(this.label, this.period);
}

// Form output for later subscription-state and persistence integration.
class SubscriptionDraft {
  final String serviceName;
  final String category;
  final double amount;
  final BillingCycle billingCycle;
  final DateTime nextPayment;
  final DateTime? trialEnds;
  final int reminderDays;
  const SubscriptionDraft({
    required this.serviceName,
    required this.category,
    required this.amount,
    required this.billingCycle,
    required this.nextPayment,
    required this.trialEnds,
    required this.reminderDays,
  });
}
