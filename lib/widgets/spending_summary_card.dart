import 'package:flutter/material.dart';

class SpendingSummaryCard extends StatelessWidget {
  const SpendingSummaryCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: SpendingItem(label: 'Weekly', amount: '\$16.18'),
              ),
              Expanded(
                child: SpendingItem(label: 'Monthly', amount: '\$70.13'),
              ),
              Expanded(
                child: SpendingItem(label: 'Yearly', amount: '\$841.56'),
              ),
            ],
          ),

          const SizedBox(height: 12),

          const Text(
            'Equivalent spending across billing periods',
            style: TextStyle(
              color: Color(0xFF64748B),
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),

          const SizedBox(height: 12),
          const Divider(height: 1, color: Color(0xFFDDE6F4)),
          const SizedBox(height: 12),

          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '5 subscriptions',
                style: TextStyle(
                  color: Color(0xFF2857D9),
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                '0 trials',
                style: TextStyle(color: Color(0xFF64748B), fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class SpendingItem extends StatelessWidget {
  final String label;
  final String amount;

  const SpendingItem({super.key, required this.label, required this.amount});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: const TextStyle(color: Color(0xFF64748B), fontSize: 12),
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            amount,
            style: const TextStyle(
              color: Color(0xFF142644),
              fontSize: 20,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

// TODO: STATE - Replace mock spending amounts
// and subscription counts with calculated values.
