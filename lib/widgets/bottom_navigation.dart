import 'package:flutter/material.dart';

class BottomNavigation extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int>? onDestinationSelected;

  const BottomNavigation({
    super.key,
    required this.selectedIndex,
    this.onDestinationSelected,
  });

  @override
  Widget build(BuildContext context) {
    const items = [
      (icon: Icons.home_outlined, label: 'Home'),
      (icon: Icons.subscriptions_outlined, label: 'Subscriptions'),
      (icon: Icons.add_circle_outline, label: 'Add item'),
      (icon: Icons.settings_outlined, label: 'Settings'),
    ];

    return Container(
      height: 72,
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: List.generate(items.length, (index) {
          final isSelected = index == selectedIndex;

          return Expanded(
            child: InkWell(
              onTap: () => onDestinationSelected?.call(index),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 58,
                    height: 30,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? const Color(0xFFEAF1FF)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Icon(
                      items[index].icon,
                      size: 22,
                      color: isSelected
                          ? const Color(0xFF2857D9)
                          : const Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    items[index].label,
                    maxLines: 1,
                    style: TextStyle(
                      color: isSelected
                          ? const Color(0xFF2857D9)
                          : const Color(0xFF64748B),
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}
