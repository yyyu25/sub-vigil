import 'package:flutter/material.dart';
import 'package:sub_vigil/widgets/ads_banner.dart';
import 'package:sub_vigil/widgets/bottom_navigation.dart';
import 'package:sub_vigil/widgets/header.dart';
import 'package:sub_vigil/widgets/next_payment_card.dart';
import 'package:sub_vigil/widgets/spending_summary_card.dart';
import 'package:sub_vigil/widgets/upcoming_subscriptions.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F8FF),

      body: SafeArea(
        child: Column(
          children: [
            // Header
            const Header(),

            // Advertisement
            const AdsBanner(),

            // Scrollable content
            Expanded(
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 16,
                  ),
                  child: Column(
                    spacing: 12,
                    children: const [
                      SpendingSummaryCard(),
                      NextPaymentCard(),
                      UpcomingSubscriptions(),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),

      bottomNavigationBar: const SafeArea(
        top: false,
        child: BottomNavigation(selectedIndex: 0),
      ),
    );
  }
}
