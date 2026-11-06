import 'package:flutter/material.dart';
import 'package:sub_vigil/models/subscription.dart';

class SubscriptionCalendar extends StatefulWidget {
  final List<Subscription> subscriptions;

  const SubscriptionCalendar({
    super.key,
    required this.subscriptions,
  });

  @override
  State<SubscriptionCalendar> createState() => _SubscriptionCalendarState();
}

class _SubscriptionCalendarState extends State<SubscriptionCalendar> {
  late DateTime _displayedMonth;
  late DateTime _selectedDate;

  static const Color _blue = Color(0xFF2857D9);
  static const Color _ink = Color(0xFF142644);
  static const Color _muted = Color(0xFF64748B);
  static const Color _border = Color(0xFFDDE6F4);

  static const List<String> _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static const List<String> _weekdays = [
    'Sun',
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
  ];

  @override
  void initState() {
    super.initState();

    final today = DateTime.now();
    _selectedDate = DateTime(today.year, today.month, today.day);
    _displayedMonth = DateTime(today.year, today.month);
  }

  void _changeMonth(int offset) {
    setState(() {
      _displayedMonth = DateTime(
        _displayedMonth.year,
        _displayedMonth.month + offset,
      );
    });
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  @override
  Widget build(BuildContext context) {
    final firstDay = DateTime(_displayedMonth.year, _displayedMonth.month, 1);

    final daysInMonth = DateTime(
      _displayedMonth.year,
      _displayedMonth.month + 1,
      0,
    ).day;

    // DateTime.weekday: Monday = 1, Sunday = 7
    // Our calendar starts on Sunday.
    final leadingDays = firstDay.weekday % 7;

    final totalCells = ((leadingDays + daysInMonth + 6) ~/ 7) * 7;
    final selectedPayments = widget.subscriptions
        .where(
          (subscription) =>
              _isSameDay(subscription.nextPayment, _selectedDate),
        )
        .toList();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _border),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Month navigation
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${_months[_displayedMonth.month - 1]} '
                '${_displayedMonth.year}',
                style: const TextStyle(
                  color: _ink,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Previous month',
                    onPressed: () => _changeMonth(-1),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  IconButton(
                    tooltip: 'Next month',
                    onPressed: () => _changeMonth(1),
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Weekday labels
          Row(
            children: _weekdays.map((day) {
              return Expanded(
                child: Center(
                  child: Text(
                    day,
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 8),

          // Calendar dates
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: totalCells,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 4,
              crossAxisSpacing: 2,
              childAspectRatio: 1,
            ),
            itemBuilder: (context, index) {
              final dayNumber = index - leadingDays + 1;

              if (dayNumber < 1 || dayNumber > daysInMonth) {
                return const SizedBox.shrink();
              }

              final date = DateTime(
                _displayedMonth.year,
                _displayedMonth.month,
                dayNumber,
              );

              final isSelected = _isSameDay(date, _selectedDate);
              final isToday = _isSameDay(date, DateTime.now());
              final hasPayment = widget.subscriptions.any(
                (subscription) => _isSameDay(subscription.nextPayment, date),
              );

              return InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () {
                  setState(() => _selectedDate = date);
                },
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? _blue
                        : hasPayment
                        ? const Color(0xFFEAF1FF)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    border: isToday && !isSelected
                        ? Border.all(color: _blue)
                        : null,
                  ),
                  child: Text(
                    '$dayNumber',
                    style: TextStyle(
                      color: isSelected ? Colors.white : _ink,
                      fontSize: 13,
                      fontWeight: isSelected
                          ? FontWeight.w600
                          : FontWeight.w400,
                    ),
                  ),
                ),
              );
            },
          ),

          const SizedBox(height: 16),
          const Divider(color: _border),
          const SizedBox(height: 12),

          Text(
            'Selected date: '
            '${_months[_selectedDate.month - 1]} '
            '${_selectedDate.day}, ${_selectedDate.year}',
            style: const TextStyle(
              color: _ink,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),

          const SizedBox(height: 8),

          if (selectedPayments.isEmpty)
            const Text(
              'No payments on this date.',
              style: TextStyle(color: _muted, fontSize: 12),
            )
          else
            for (final subscription in selectedPayments)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        subscription.serviceName,
                        style: const TextStyle(
                          color: _ink,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    Text(
                      r'$' +
                          (subscription.amountMinor / 100).toStringAsFixed(2),
                      style: const TextStyle(color: _ink, fontSize: 13),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}
