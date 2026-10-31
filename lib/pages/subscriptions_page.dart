import 'package:flutter/material.dart';
import 'package:sub_vigil/widgets/subscription_calendar.dart';

// TODO: MODEL - Replace mock records with Subscription models.
class _MockSubscription {
  final String name;
  final String initial;
  final String category;
  final String price;
  final String billingDate;
  final bool isUrgent;

  const _MockSubscription({
    required this.name,
    required this.initial,
    required this.category,
    required this.price,
    required this.billingDate,
    this.isUrgent = false,
  });
}

class SubscriptionsPage extends StatefulWidget {
  const SubscriptionsPage({super.key});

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

  static const List<_MockSubscription> _subscriptions = [
    _MockSubscription(
      name: 'Max (HBO)',
      initial: 'M',
      category: 'Entertainment',
      price: '\$16.99',
      billingDate: 'Oct 18 · Tomorrow',
      isUrgent: true,
    ),
    _MockSubscription(
      name: 'Netflix',
      initial: 'N',
      category: 'Entertainment',
      price: '\$17.99',
      billingDate: 'Nov 6 · In 20 days',
    ),
    _MockSubscription(
      name: 'Disney+',
      initial: 'D+',
      category: 'Entertainment',
      price: '\$16.99',
      billingDate: 'Nov 6 · In 20 days',
    ),
    _MockSubscription(
      name: 'Peacock',
      initial: 'P',
      category: 'Entertainment',
      price: '\$6.17',
      billingDate: 'Nov 18 · In 32 days',
    ),
    _MockSubscription(
      name: 'Spotify',
      initial: 'S',
      category: 'Music',
      price: '\$11.99',
      billingDate: 'Nov 24 · In 38 days',
    ),
  ];

  // TODO: STATE - Replace local state with SubscriptionCubit.
  List<_MockSubscription> get _filteredSubscriptions {
    return _subscriptions.where((subscription) {
      final matchesSearch = subscription.name.toLowerCase().contains(
        _searchQuery.toLowerCase().trim(),
      );

      final matchesCategory =
          _selectedCategory == 'All' ||
          subscription.category == _selectedCategory ||
          (_selectedCategory == 'Other' &&
              !_categories.contains(subscription.category));

      return matchesSearch && matchesCategory;
    }).toList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredSubscriptions;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          // Subscription count and layout switch
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                '5 subscriptions',
                style: TextStyle(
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
                      onPressed: () {
                        setState(() => _isCalendarView = false);
                      },
                    ),

                    _viewButton(
                      icon: Icons.calendar_month_outlined,
                      selected: _isCalendarView,
                      onPressed: () {
                        setState(() => _isCalendarView = true);
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Search bar
          TextField(
            controller: _searchController,
            onChanged: (value) {
              setState(() => _searchQuery = value);
            },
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

          // Horizontally scrollable category filters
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

          // Subscription results
          if (_isCalendarView)
            const SubscriptionCalendar()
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
                  for (var i = 0; i < filtered.length; i++) ...[
                    _SubscriptionCard(subscription: filtered[i]),
                    if (i < filtered.length - 1)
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
  final _MockSubscription subscription;

  const _SubscriptionCard({required this.subscription});
  @override
  Widget build(BuildContext context) {
    final icon = Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: const Color(0xFFEAF1FF),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        subscription.initial,
        style: const TextStyle(
          color: Color(0xFF2857D9),
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      ),
    );

    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          subscription.name,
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
          style: const TextStyle(color: Color(0xFF64748B), fontSize: 12),
        ),
        Text(
          subscription.billingDate,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: subscription.isUrgent
                ? const Color(0xFFB42318)
                : const Color(0xFF64748B),
            fontSize: 12,
          ),
        ),
      ],
    );

    final price = Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          subscription.price,
          style: const TextStyle(
            color: Color(0xFF142644),
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
        const Text(
          '/ month',
          style: TextStyle(color: Color(0xFF64748B), fontSize: 12),
        ),
      ],
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          icon,
          const SizedBox(width: 12),
          Expanded(child: details),
          const SizedBox(width: 8),
          price,
        ],
      ),
    );
  }
}
