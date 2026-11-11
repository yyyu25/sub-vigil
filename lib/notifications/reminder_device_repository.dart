import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_timezone/flutter_timezone.dart';

abstract interface class ReminderDeviceRepository {
  Future<void> register(String uid, String token);
  Future<void> remove(String token);
}

class FirestoreReminderDeviceRepository implements ReminderDeviceRepository {
  final FirebaseFirestore _firestore;
  final Future<String> Function() _timeZone;

  FirestoreReminderDeviceRepository({
    FirebaseFirestore? firestore,
    Future<String> Function()? timeZone,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _timeZone = timeZone ?? _deviceTimeZone;

  static Future<String> _deviceTimeZone() async =>
      (await FlutterTimezone.getLocalTimezone()).identifier;

  DocumentReference<Map<String, dynamic>> _device(String token) => _firestore
      .collection('reminderDevices')
      .doc(base64Url.encode(utf8.encode(token)));

  @override
  Future<void> register(String uid, String token) async {
    await _device(token)
        .set({
          'uid': uid,
          'token': token,
          'timeZone': await _timeZone(),
          'updatedAt': FieldValue.serverTimestamp(),
        })
        .timeout(const Duration(seconds: 10));
  }

  @override
  Future<void> remove(String token) =>
      _device(token).delete().timeout(const Duration(seconds: 10));
}
