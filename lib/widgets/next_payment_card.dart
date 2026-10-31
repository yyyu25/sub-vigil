import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:sub_vigil/data/mock_subscriptions.dart';
import 'package:sub_vigil/navigation/app_router.dart';

class NextPaymentCard extends StatelessWidget {
  const NextPaymentCard({super.key});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () {
        final subscription = MockSubscription.items.firstWhere(
          (item) => item.name == 'Max (HBO)',
        );

        context.push(
          AppRoutes.subscriptionDetails,
          extra: subscription.toDraft(),
        );
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: const Color(0xFFDDE6F4)),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title
            const Row(
              children: [
                Icon(
                  Icons.calendar_today_outlined,
                  size: 24,
                  color: Color(0xFF2857D9),
                ),
                SizedBox(width: 12),
                Text(
                  'Next payment',
                  style: TextStyle(
                    color: Color(0xFF142644),
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),

            // Subscription name and amount
            const Row(
              children: [
                Expanded(
                  child: Text(
                    'Max (HBO)',
                    style: TextStyle(color: Color(0xFF142644), fontSize: 14),
                  ),
                ),
                Text(
                  '\$16.99',
                  style: TextStyle(
                    color: Color(0xFF142644),
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 4),

            // TODO: MODEL - Replace mock billing date with
            // a date from the Subscription model.
            const Padding(
              padding: EdgeInsets.only(left: 36),
              child: Text(
                'Tomorrow · Oct 18',
                style: TextStyle(color: Color(0xFFB42318), fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
