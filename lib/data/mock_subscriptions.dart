// TODO: MODEL - Replace mock records with Subscription models.
import 'package:sub_vigil/models/subscription_draft.dart';

class MockSubscription {
  final String name;
  final String initial;
  final String category;
  final String price;
  final String billingDate;
  final bool isUrgent;
  final DateTime nextPayment;

  static final List<MockSubscription> items = [
    MockSubscription(
      name: 'Max (HBO)',
      initial: 'M',
      category: 'Entertainment',
      price: '\$16.99',
      billingDate: 'Oct 18 · Tomorrow',
      nextPayment: DateTime(2026, 11, 1),
      isUrgent: true,
    ),
    MockSubscription(
      name: 'Netflix',
      initial: 'N',
      category: 'Entertainment',
      price: '\$17.99',
      billingDate: 'Nov 6 · In 20 days',
      nextPayment: DateTime(2026, 11, 6),
    ),
    MockSubscription(
      name: 'Disney+',
      initial: 'D+',
      category: 'Entertainment',
      price: '\$16.99',
      billingDate: 'Nov 6 · In 20 days',
      nextPayment: DateTime(2026, 11, 6),
    ),
    MockSubscription(
      name: 'Peacock',
      initial: 'P',
      category: 'Entertainment',
      price: '\$6.17',
      billingDate: 'Nov 18 · In 32 days',
      nextPayment: DateTime(2026, 11, 18),
    ),
    MockSubscription(
      name: 'Spotify',
      initial: 'S',
      category: 'Music',
      price: '\$11.99',
      billingDate: 'Nov 24 · In 38 days',
      nextPayment: DateTime(2026, 11, 24),
    ),
    // Netflix、Disney+、Peacock、Spotify
  ];

  const MockSubscription({
    required this.name,
    required this.initial,
    required this.category,
    required this.price,
    required this.billingDate,
    this.isUrgent = false,
    required this.nextPayment,
  });
  SubscriptionDraft toDraft() {
    return SubscriptionDraft(
      serviceName: name,
      category: category,
      amountMinor: (double.parse(price.replaceAll('\$', '')) * 100).round(),
      billingCycle: BillingCycle.monthly,
      nextPayment: nextPayment,
      trialEnds: null,
      reminderDays: 3,
    );
  }
}
