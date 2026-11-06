import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sub_vigil/data/subscription_firestore_mapper.dart';
import 'package:sub_vigil/models/subscription.dart';
import 'package:sub_vigil/models/subscription_draft.dart';

void main() {
  test('converts a subscription to Firestore fields', () {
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
      createdAt: DateTime(2026, 11, 4, 10),
      updatedAt: DateTime(2026, 11, 4, 10),
    );

    final fields = SubscriptionFirestoreMapper.toMap(subscription);

    expect(fields['serviceName'], 'Netflix');
    expect(fields['category'], 'Entertainment');
    expect(fields['amountMinor'], 1799);
    expect(fields['currencyCode'], 'USD');
    expect(fields['billingCycle'], 'monthly');
    expect(fields['nextPayment'], isA<Timestamp>());
    expect(
      (fields['nextPayment'] as Timestamp).toDate(),
      DateTime(2026, 11, 6),
    );
    expect(fields['trialEnds'], isNull);
    expect(fields['reminderDays'], 3);
    expect(fields['status'], 'active');
    expect(fields['createdAt'], isA<Timestamp>());
    expect(fields['updatedAt'], isA<Timestamp>());
  });
  test('converts Firestore fields to a subscription', () {
    final createdAt = DateTime(2026, 11, 4, 10);
    final updatedAt = DateTime(2026, 11, 5, 12);

    final fields = <String, Object?>{
      'serviceName': 'Spotify',
      'category': 'Music',
      'amountMinor': 1199,
      'currencyCode': 'USD',
      'billingCycle': 'monthly',
      'nextPayment': Timestamp.fromDate(DateTime(2026, 11, 24)),
      'trialEnds': null,
      'reminderDays': 3,
      'status': 'active',
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };

    final subscription = SubscriptionFirestoreMapper.fromMap(
      id: 'spotify-1',
      data: fields,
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
