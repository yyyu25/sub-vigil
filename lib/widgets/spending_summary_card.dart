import 'package:flutter/material.dart';

class SpendingSummaryCard extends StatelessWidget {
  final String weeklyAmount;
  final String monthlyAmount;
  final String yearlyAmount;
  final int subscriptionCount;
  final int trialCount;

  const SpendingSummaryCard({
    super.key,
    required this.weeklyAmount,
    required this.monthlyAmount,
    required this.yearlyAmount,
    required this.subscriptionCount,
    required this.trialCount,
  });

  @override
  Widget build(BuildContext context) {
    final subscriptionLabel = subscriptionCount == 1
        ? '1 subscription'
        : '$subscriptionCount subscriptions';
    final trialLabel =
        trialCount == 1 ? '1 trial' : '$trialCount trials';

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
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: SpendingItem(label: 'Weekly', amount: weeklyAmount),
              ),
              Expanded(
                child: SpendingItem(label: 'Monthly', amount: monthlyAmount),
              ),
              Expanded(
                child: SpendingItem(label: 'Yearly', amount: yearlyAmount),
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                subscriptionLabel,
                style: const TextStyle(
                  color: Color(0xFF2857D9),
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                trialLabel,
                style: const TextStyle(
                  color: Color(0xFF64748B),
                  fontSize: 12,
                ),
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
