import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sub_vigil/models/subscription.dart';
import 'package:sub_vigil/models/subscription_draft.dart';
import 'package:sub_vigil/widgets/subscription_calendar.dart';

void main() {
  testWidgets('calendar shows payments for the selected date', (tester) async {
    final today = DateTime.now();
    final subscription = Subscription(
      id: 'netflix-1',
      serviceName: 'Netflix',
      category: 'Entertainment',
      amountMinor: 1799,
      currencyCode: 'USD',
      billingCycle: BillingCycle.monthly,
      nextPayment: DateTime(today.year, today.month, today.day),
      trialEnds: null,
      reminderDays: 3,
      status: SubscriptionStatus.active,
      createdAt: today,
      updatedAt: today,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: SubscriptionCalendar(subscriptions: [subscription]),
          ),
        ),
      ),
    );

    // Initially, no date is selected.
    expect(find.text('Select a date to view payments.'), findsOneWidget);

    // Select the payment date.
    final paymentDay = find.text('${subscription.nextPayment.day}');
    await tester.ensureVisible(paymentDay);
    await tester.tap(paymentDay);
    await tester.pumpAndSettle();

    // Payment details should now appear.
    expect(find.text('Netflix'), findsOneWidget);
    expect(find.text(r'$17.99'), findsOneWidget);
  });
}
