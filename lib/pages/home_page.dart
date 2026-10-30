import 'package:flutter/material.dart';
import 'package:sub_vigil/widgets/next_payment_card.dart';
import 'package:sub_vigil/widgets/spending_summary_card.dart';
import 'package:sub_vigil/widgets/upcoming_subscriptions.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) => const SingleChildScrollView(
    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 16),
    child: Column(
      spacing: 12,
      children: [
        SpendingSummaryCard(),
        NextPaymentCard(),
        UpcomingSubscriptions(),
      ],
    ),
  );
}
