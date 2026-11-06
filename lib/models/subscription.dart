import 'package:sub_vigil/models/subscription_draft.dart';

class Subscription {
  final String id;
  final String serviceName;
  final String category;
  final int amountMinor;
  final String currencyCode;
  final BillingCycle billingCycle;
  final DateTime nextPayment;
  final DateTime? trialEnds;
  final int reminderDays;
  final SubscriptionStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Subscription({
    required this.id,
    required this.serviceName,
    required this.category,
    required this.amountMinor,
    required this.currencyCode,
    required this.billingCycle,
    required this.nextPayment,
    required this.trialEnds,
    required this.reminderDays,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Subscription.fromDraft({
    required String id,
    required SubscriptionDraft draft,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) {
    return Subscription(
      id: id,
      serviceName: draft.serviceName,
      category: draft.category,
      amountMinor: draft.amountMinor,
      currencyCode: draft.currencyCode,
      billingCycle: draft.billingCycle,
      nextPayment: draft.nextPayment,
      trialEnds: draft.trialEnds,
      reminderDays: draft.reminderDays,
      status: draft.status,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
