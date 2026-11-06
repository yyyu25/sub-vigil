import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:sub_vigil/models/subscription.dart';
import 'package:sub_vigil/models/subscription_draft.dart';

class SubscriptionFirestoreMapper {
  const SubscriptionFirestoreMapper._();

  static Map<String, Object?> toMap(Subscription subscription) {
    return {
      'serviceName': subscription.serviceName,
      'category': subscription.category,
      'amountMinor': subscription.amountMinor,
      'currencyCode': subscription.currencyCode,
      'billingCycle': subscription.billingCycle.name,
      'nextPayment': Timestamp.fromDate(subscription.nextPayment),
      'trialEnds': subscription.trialEnds == null
          ? null
          : Timestamp.fromDate(subscription.trialEnds!),
      'reminderDays': subscription.reminderDays,
      'status': subscription.status.name,
      'createdAt': Timestamp.fromDate(subscription.createdAt),
      'updatedAt': Timestamp.fromDate(subscription.updatedAt),
    };
  }

  static Subscription fromMap({
    required String id,
    required Map<String, Object?> data,
  }) {
    final trialEnds = data['trialEnds'];

    return Subscription(
      id: id,
      serviceName: data['serviceName'] as String,
      category: data['category'] as String,
      amountMinor: (data['amountMinor'] as num).toInt(),
      currencyCode: data['currencyCode'] as String,
      billingCycle: BillingCycle.values.byName(data['billingCycle'] as String),
      nextPayment: (data['nextPayment'] as Timestamp).toDate(),
      trialEnds: trialEnds == null ? null : (trialEnds as Timestamp).toDate(),
      reminderDays: (data['reminderDays'] as num).toInt(),
      status: SubscriptionStatus.values.byName(data['status'] as String),
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }
}
