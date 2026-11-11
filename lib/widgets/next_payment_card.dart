import 'package:flutter/material.dart';
import 'package:sub_vigil/models/subscription.dart';
import 'package:sub_vigil/models/subscription_calculations.dart';

class NextPaymentCard extends StatelessWidget {
  final Subscription? subscription;
  final VoidCallback? onTap;

  const NextPaymentCard({super.key, required this.subscription, this.onTap});

  @override
  Widget build(BuildContext context) {
    final item = subscription;

    final paymentDate = item == null
        ? null
        : nextPaymentOnOrAfter(item, DateTime.now());

    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: item == null ? null : onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
            const SizedBox(height: 6),
            if (item == null)
              const Text(
                'No payments in the next 30 days.',
                style: TextStyle(color: Color(0xFF64748B), fontSize: 12),
              )
            else ...[
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAF1FF),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      item.serviceName.trim().isEmpty
                          ? '?'
                          : item.serviceName
                                .trim()
                                .substring(0, 1)
                                .toUpperCase(),
                      style: const TextStyle(
                        color: Color(0xFF2857D9),
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          item.serviceName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF142644),
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          _dateLabel(context, paymentDate!),
                          style: const TextStyle(
                            color: Color(0xFFB42318),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _money(item.amountMinor),
                    style: const TextStyle(
                      color: Color(0xFF142644),
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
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
    return '$formatted · $relative';
  }
}
