import 'package:flutter/material.dart';
import 'package:sub_vigil/widgets/ads_banner.dart';
import 'package:sub_vigil/widgets/bottom_navigation.dart';
import 'package:sub_vigil/widgets/header.dart';

class AppScaffold extends StatelessWidget {
  final String title;
  final String subtitle;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final Widget child;
  final bool isPro;
  final bool showBackButton;

  const AppScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.child,
    this.isPro = false,
    this.showBackButton = false,
  });

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      bottom: false,
      child: Column(
        children: [
          Header(
            title: title,
            subtitle: subtitle,
            isPro: isPro,
            showBackButton: showBackButton,
          ),
          if (!isPro) const AdsBanner(),
          Expanded(child: child),
        ],
      ),
    ),
    bottomNavigationBar: SafeArea(
      top: false,
      child: BottomNavigation(
        selectedIndex: selectedIndex,
        onDestinationSelected: onDestinationSelected,
      ),
    ),
  );
}
