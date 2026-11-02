import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:sub_vigil/widgets/upcoming_subscription_item.dart';
import 'package:sub_vigil/data/mock_subscriptions.dart';
import 'package:sub_vigil/navigation/app_router.dart';

class UpcomingSubscriptions extends StatelessWidget {
  const UpcomingSubscriptions({super.key});

  @override
  Widget build(BuildContext context) {
    // TODO: MODEL - Replace these mock records with
    // Subscription model data.
    // TODO: STATE - Read upcoming subscriptions
    // from SubscriptionCubit.
    void openSubscription(String name) {
      final subscription = MockSubscription.items.firstWhere(
        (item) => item.name == name,
      );

      context.push(
        AppRoutes.subscriptionDetails,
        extra: subscription.toDraft(),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Upcoming',
              style: TextStyle(
                color: Color(0xFF142644),
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            TextButton(
              onPressed: () => context.goNamed('subscriptions'),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('See all'),
                  Icon(Icons.chevron_right, size: 18),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: 8),

        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: const Color(0xFFDDE6F4)),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            children: [
              UpcomingSubscriptionItem(
                initial: 'M',
                name: 'Max (HBO)',
                category: 'Entertainment',
                price: '\$16.99',
                billingPeriod: '/ month',
                billingDate: 'Tomorrow · Oct 18',
                isUrgent: true,
                onTap: () => openSubscription('Max (HBO)'),
              ),

              Divider(height: 1, color: Color(0xFFDDE6F4)),

              UpcomingSubscriptionItem(
                initial: 'N',
                name: 'Netflix',
                category: 'Entertainment',
                price: '\$17.99',
                billingPeriod: '/ month',
                billingDate: 'Nov 6 · In 20 days',
                onTap: () => openSubscription('Netflix'),
              ),

              Divider(height: 1, color: Color(0xFFDDE6F4)),

              UpcomingSubscriptionItem(
                initial: 'D+',
                name: 'Disney+',
                category: 'Entertainment',
                price: '\$16.99',
                billingPeriod: '/ month',
                billingDate: 'Nov 6 · In 20 days',
                onTap: () => openSubscription('Disney+'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
