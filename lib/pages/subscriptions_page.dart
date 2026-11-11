import 'package:flutter/material.dart';
import 'package:sub_vigil/models/subscription.dart';
import 'package:sub_vigil/state/subscription_controller.dart';
import 'package:sub_vigil/widgets/subscription_calendar.dart';
import 'package:go_router/go_router.dart';
import 'package:sub_vigil/models/subscription_calculations.dart';

class SubscriptionsPage extends StatefulWidget {
  final SubscriptionController controller;

  const SubscriptionsPage({super.key, required this.controller});

  @override
  State<SubscriptionsPage> createState() => _SubscriptionsPageState();
}

class _SubscriptionsPageState extends State<SubscriptionsPage> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedCategory = 'All';
  bool _isCalendarView = false;

  static const List<String> _categories = [
    'All',
    'Entertainment',
    'Software',
    'Food & groceries',
    'Utilities',
    'Other',
  ];

  List<Subscription> get _filteredSubscriptions {
    return widget.controller.subscriptions.where((subscription) {
      final matchesSearch =
          _isCalendarView ||
          subscription.serviceName.toLowerCase().contains(
            _searchQuery.toLowerCase().trim(),
          );
      final matchesCategory =
          _selectedCategory == 'All' ||
          subscription.category == _selectedCategory ||
          (_selectedCategory == 'Other' &&
              !_categories.contains(subscription.category));
      return matchesSearch && matchesCategory;
    }).toList()..sort(
      (a, b) =>
          a.serviceName.toLowerCase().compareTo(b.serviceName.toLowerCase()),
    );
  }

  void _openSubscription(Subscription subscription) {
    context.pushNamed('subscriptionDetails', extra: subscription);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        if (widget.controller.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        if (widget.controller.error != null &&
            widget.controller.subscriptions.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text('Could not load your subscriptions. Try again.'),
            ),
          );
        }
        return _buildContent();
      },
    );
  }

  Widget _buildContent() {
    final filtered = _filteredSubscriptions;
    final count = filtered.length;
    final countLabel = count == 1 ? '1 subscription' : '$count subscriptions';

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                countLabel,
                style: const TextStyle(
                  color: Color(0xFF142644),
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: const Color(0xFFDDE6F4)),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _viewButton(
                      icon: Icons.format_list_bulleted,
                      selected: !_isCalendarView,
                      onPressed: () => setState(() => _isCalendarView = false),
                    ),
                    _viewButton(
                      icon: Icons.calendar_month_outlined,
                      selected: _isCalendarView,
                      onPressed: () => setState(() => _isCalendarView = true),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (!_isCalendarView)
            TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _searchQuery = value),
              decoration: InputDecoration(
                hintText: 'Search subscriptions',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: const Color(0xFFF5F8FF),
                contentPadding: const EdgeInsets.symmetric(
                  vertical: 12,
                  horizontal: 14,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFDDE6F4)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFDDE6F4)),
                ),
              ),
            ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              spacing: 8,
              children: _categories.map((category) {
                final isSelected = _selectedCategory == category;
                return ChoiceChip(
                  label: Text(category),
                  selected: isSelected,
                  showCheckmark: false,
                  onSelected: (_) {
                    setState(() => _selectedCategory = category);
                  },
                  selectedColor: const Color(0xFF2857D9),
                  backgroundColor: Colors.white,
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.white : const Color(0xFF64748B),
                    fontSize: 12,
                  ),
                  side: BorderSide(
                    color: isSelected
                        ? const Color(0xFF2857D9)
                        : const Color(0xFFDDE6F4),
                  ),
                );
              }).toList(),
            ),
          ),
          if (_isCalendarView)
            SubscriptionCalendar(subscriptions: filtered)
          else if (filtered.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(child: Text('No subscriptions found.')),
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: const Color(0xFFDDE6F4)),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  for (var index = 0; index < filtered.length; index++) ...[
                    _SubscriptionCard(
                      subscription: filtered[index],
                      onTap: () => _openSubscription(filtered[index]),
                    ),
                    if (index < filtered.length - 1)
                      const Divider(height: 1, color: Color(0xFFDDE6F4)),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _viewButton({
    required IconData icon,
    required bool selected,
    required VoidCallback onPressed,
  }) {
    return Material(
      color: selected ? const Color(0xFFEAF1FF) : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          width: 44,
          height: 36,
          child: Icon(
            icon,
            size: 20,
            color: selected ? const Color(0xFF2857D9) : const Color(0xFF64748B),
          ),
        ),
      ),
    );
  }
}

class _SubscriptionCard extends StatelessWidget {
  final Subscription subscription;
  final VoidCallback onTap;

  const _SubscriptionCard({required this.subscription, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final name = subscription.serviceName;
    final initial = name.trim().isEmpty
        ? '?'
        : name.trim().substring(0, 1).toUpperCase();
    final paymentDate = nextPaymentOnOrAfter(subscription, DateTime.now());

    final formattedDate = MaterialLocalizations.of(
      context,
    ).formatMediumDate(paymentDate);
    final price = r'$' + (subscription.amountMinor / 100).toStringAsFixed(2);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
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
                initial,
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
                    subscription.serviceName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF142644),
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    subscription.category,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF64748B),
                      fontSize: 12,
                    ),
                  ),
                  Text(
                    formattedDate,
                    style: const TextStyle(
                      color: Color(0xFF64748B),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  price,
                  style: const TextStyle(
                    color: Color(0xFF142644),
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  '/ ${subscription.billingCycle.period}',
                  style: const TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
