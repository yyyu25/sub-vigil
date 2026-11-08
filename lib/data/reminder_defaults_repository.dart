import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:sub_vigil/models/reminder_defaults.dart';

abstract interface class ReminderDefaultsRepository {
  Future<ReminderDefaults?> load(String uid);
  Future<void> save(String uid, ReminderDefaults defaults);
}

class FirestoreReminderDefaultsRepository
    implements ReminderDefaultsRepository {
  final FirebaseFirestore _firestore;

  FirestoreReminderDefaultsRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _preferences(String uid) => _firestore
      .collection('users')
      .doc(uid)
      .collection('settings')
      .doc('preferences');

  @override
  Future<ReminderDefaults?> load(String uid) async {
    final data = (await _preferences(uid).get()).data();
    if (data == null) return null;

    final days = data['reminderDays'];
    final minutes = data['reminderMinutes'];
    if (days is! int ||
        !ReminderDefaults.supportedDays.contains(days) ||
        minutes is! int ||
        minutes < 0 ||
        minutes >= 24 * 60) {
      throw const FormatException('Invalid reminder defaults.');
    }
    return ReminderDefaults(
      days: days,
      time: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
    );
  }

  @override
  Future<void> save(String uid, ReminderDefaults defaults) =>
      _preferences(uid).set({
        'reminderDays': defaults.days,
        'reminderMinutes': defaults.time.hour * 60 + defaults.time.minute,
      });
}
