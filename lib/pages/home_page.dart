import 'package:flutter/material.dart';
import 'package:sub_vigil/models/subscription_calculations.dart';
import 'package:sub_vigil/models/subscription_draft.dart';
import 'package:sub_vigil/state/subscription_controller.dart';
import 'package:sub_vigil/widgets/next_payment_card.dart';
import 'package:sub_vigil/widgets/spending_summary_card.dart';
import 'package:sub_vigil/widgets/upcoming_subscriptions.dart';
import 'package:go_router/go_router.dart';
import 'package:sub_vigil/models/subscription.dart';

class HomePage extends StatelessWidget {
  final SubscriptionController controller;

  const HomePage({super.key, required this.controller});

  void _openSubscription(BuildContext context, Subscription subscription) {
    context.pushNamed('subscriptionDetails', extra: subscription);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        if (controller.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        if (controller.error != null && controller.subscriptions.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text('Could not load your subscriptions. Try again.'),
            ),
          );
        }

        final subscriptions = controller.subscriptions;
        final monthlyMinor = monthlyTotalsByCurrency(subscriptions)['USD'] ?? 0;
        final weeklyMinor = monthlyMinor * 12 / 52;
        final yearlyMinor = monthlyMinor * 12;
        final upcoming = upcomingSubscriptions(
          subscriptions,
          today: DateTime.now(),
        );
        final today = DateTime.now();
        final trialCount = subscriptions.where((subscription) {
          final trialEnd = subscription.trialEnds;
          if (subscription.status != SubscriptionStatus.active ||
              trialEnd == null) {
            return false;
          }
          final end = DateTime(trialEnd.year, trialEnd.month, trialEnd.day);
          final start = DateTime(today.year, today.month, today.day);
          return !end.isBefore(start);
        }).length;

        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            spacing: 12,
            children: [
              SpendingSummaryCard(
                weeklyAmount: _money(weeklyMinor),
                monthlyAmount: _money(monthlyMinor),
                yearlyAmount: _money(yearlyMinor),
                subscriptionCount: subscriptions.length,
                trialCount: trialCount,
              ),
              NextPaymentCard(
                subscription: upcoming.firstOrNull,
                onTap: upcoming.isEmpty
                    ? null
                    : () => _openSubscription(context, upcoming.first),
              ),

              UpcomingSubscriptions(
                subscriptions: upcoming.take(3).toList(),
                onSubscriptionTap: (subscription) =>
                    _openSubscription(context, subscription),
              ),
            ],
          ),
        );
      },
    );
  }

  String _money(double amountMinor) =>
      r'$' + (amountMinor / 100).toStringAsFixed(2);
}
