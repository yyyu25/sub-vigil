import 'package:flutter/material.dart';
import 'package:sub_vigil/models/subscription.dart';
import 'package:sub_vigil/models/subscription_draft.dart';

class SubscriptionCalendar extends StatefulWidget {
  final List<Subscription> subscriptions;

  const SubscriptionCalendar({super.key, required this.subscriptions});

  @override
  State<SubscriptionCalendar> createState() => _SubscriptionCalendarState();
}

class _SubscriptionCalendarState extends State<SubscriptionCalendar> {
  late DateTime _displayedMonth;
  DateTime? _selectedDate;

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
    _displayedMonth = DateTime(today.year, today.month);
  }

  void _changeMonth(int offset) {
    setState(() {
      _displayedMonth = DateTime(
        _displayedMonth.year,
        _displayedMonth.month + offset,
      );

      _selectedDate = null;
    });
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  bool _hasPaymentOn(Subscription subscription, DateTime date) {
    final start = DateUtils.dateOnly(subscription.nextPayment);
    final target = DateUtils.dateOnly(date);

    // Do not generate payments before the next payment date.
    if (target.isBefore(start)) return false;

    switch (subscription.billingCycle) {
      case BillingCycle.weekly:
        final days = DateTime.utc(
          target.year,
          target.month,
          target.day,
        ).difference(DateTime.utc(start.year, start.month, start.day)).inDays;
        return days % 7 == 0;

      case BillingCycle.monthly:
        final months =
            (target.year - start.year) * 12 + (target.month - start.month);

        if (months < 0) return false;

        // Clamp the original billing day to the target month's last day.
        final lastDay = DateTime(target.year, target.month + 1, 0).day;

        final expectedDay = start.day > lastDay ? lastDay : start.day;

        return target.day == expectedDay;

      case BillingCycle.yearly:
        final years = target.year - start.year;

        if (years < 0 || target.month != start.month) {
          return false;
        }

        // Handles February 29 in non-leap years.
        final lastDay = DateTime(target.year, target.month + 1, 0).day;

        final expectedDay = start.day > lastDay ? lastDay : start.day;

        return target.day == expectedDay;
    }
  }

  @override
  Widget build(BuildContext context) {
    final today = DateUtils.dateOnly(DateTime.now());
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

    final selectedDate = _selectedDate;

    final selectedPayments =
        selectedDate == null || selectedDate.isBefore(today)
        ? <Subscription>[]
        : widget.subscriptions
              .where(
                (subscription) => _hasPaymentOn(subscription, selectedDate),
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
              mainAxisSpacing: 2,
              crossAxisSpacing: 2,
              childAspectRatio: 1.3,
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

              final isSelected =
                  _selectedDate != null && _isSameDay(date, _selectedDate!);

              final isToday = _isSameDay(date, today);
              final isPast = date.isBefore(today);

              final hasPayment =
                  !isPast &&
                  widget.subscriptions.any(
                    (subscription) => _hasPaymentOn(subscription, date),
                  );

              return InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () {
                  setState(() => _selectedDate = date);
                },
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isSelected ? _blue : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    border: isToday
                        ? Border.all(color: isSelected ? _ink : _blue, width: 2)
                        : null,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '$dayNumber',
                        style: TextStyle(
                          color: isSelected
                              ? Colors.white
                              : isPast
                              ? const Color(0xFF94A3B8)
                              : _ink,
                          fontSize: 13,
                          fontWeight: isSelected
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                      const SizedBox(height: 3),
                      if (hasPayment)
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: isSelected ? Colors.white : _blue,
                            shape: BoxShape.circle,
                          ),
                        )
                      else
                        const SizedBox(height: 6),
                    ],
                  ),
                ),
              );
            },
          ),

          if (selectedDate != null) ...[
            const SizedBox(height: 16),
            const Divider(color: _border),
            const SizedBox(height: 12),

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
        ],
      ),
    );
  }
}
