import 'package:flutter/material.dart';
import 'package:sub_vigil/models/subscription.dart';

class NextPaymentCard extends StatelessWidget {
  final Subscription? subscription;
  final VoidCallback? onTap;

  const NextPaymentCard({super.key, required this.subscription, this.onTap});

  @override
  Widget build(BuildContext context) {
    final item = subscription;
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: item == null ? null : onTap,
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
            if (item == null)
              const Text(
                'No payments in the next 30 days.',
                style: TextStyle(color: Color(0xFF64748B), fontSize: 12),
              )
            else ...[
              Row(
                children: [
                  Expanded(
                    child: Text(
                      item.serviceName,
                      style: const TextStyle(
                        color: Color(0xFF142644),
                        fontSize: 14,
                      ),
                    ),
                  ),
                  Text(
                    _money(item.amountMinor),
                    style: const TextStyle(
                      color: Color(0xFF142644),
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Padding(
                padding: const EdgeInsets.only(left: 36),
                child: Text(
                  _dateLabel(context, item.nextPayment),
                  style: const TextStyle(
                    color: Color(0xFFB42318),
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _money(int amountMinor) =>
      r'$' + (amountMinor / 100).toStringAsFixed(2);

  String _dateLabel(BuildContext context, DateTime date) {
    final today = DateTime.now();
    final start = DateTime(today.year, today.month, today.day);
    final target = DateTime(date.year, date.month, date.day);
    final difference = target.difference(start).inDays;
    final relative = switch (difference) {
      0 => 'Today',
      1 => 'Tomorrow',
      _ => 'In $difference days',
    };
    final formatted = MaterialLocalizations.of(context).formatMediumDate(date);
    return '$relative · $formatted';
  }
}
