import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:sub_vigil/models/subscription.dart';
import 'package:sub_vigil/widgets/upcoming_subscription_item.dart';

class UpcomingSubscriptions extends StatelessWidget {
  final List<Subscription> subscriptions;
  final ValueChanged<Subscription>? onSubscriptionTap;

  const UpcomingSubscriptions({
    super.key,
    required this.subscriptions,
    this.onSubscriptionTap,
  });

  @override
  Widget build(BuildContext context) {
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
          child: subscriptions.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Text(
                    'No upcoming payments.',
                    style: TextStyle(color: Color(0xFF64748B), fontSize: 12),
                  ),
                )
              : Column(
                  children: [
                    for (
                      var index = 0;
                      index < subscriptions.length;
                      index++
                    ) ...[
                      UpcomingSubscriptionItem(
                        initial: _initial(subscriptions[index].serviceName),
                        name: subscriptions[index].serviceName,
                        category: subscriptions[index].category,
                        price: _money(subscriptions[index].amountMinor),
                        billingPeriod:
                            '/ ${subscriptions[index].billingCycle.period}',
                        billingDate: _dateLabel(
                          context,
                          subscriptions[index].nextPayment,
                        ),
                        isUrgent:
                            _daysUntil(subscriptions[index].nextPayment) <= 1,
                        onTap: onSubscriptionTap == null
                            ? null
                            : () => onSubscriptionTap!(subscriptions[index]),
                      ),
                      if (index < subscriptions.length - 1)
                        const Divider(height: 1, color: Color(0xFFDDE6F4)),
                    ],
                  ],
                ),
        ),
      ],
    );
  }

  String _initial(String name) =>
      name.trim().isEmpty ? '?' : name.trim().substring(0, 1).toUpperCase();

  String _money(int amountMinor) =>
      r'$' + (amountMinor / 100).toStringAsFixed(2);

  int _daysUntil(DateTime date) {
    final today = DateTime.now();
    final start = DateTime(today.year, today.month, today.day);
    final target = DateTime(date.year, date.month, date.day);
    return target.difference(start).inDays;
  }

  String _dateLabel(BuildContext context, DateTime date) {
    final difference = _daysUntil(date);
    final relative = switch (difference) {
      0 => 'Today',
      1 => 'Tomorrow',
      _ => 'In $difference days',
    };
    final formatted = MaterialLocalizations.of(context).formatMediumDate(date);
    return '$formatted · $relative';
  }
}
