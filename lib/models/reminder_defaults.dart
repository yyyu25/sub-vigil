import 'package:flutter/material.dart';

class ReminderDefaults {
  static const supportedDays = [1, 3, 7, 15, 30];

  final int days;
  final TimeOfDay time;

  const ReminderDefaults({
    this.days = 3,
    this.time = const TimeOfDay(hour: 9, minute: 0),
  });
}
