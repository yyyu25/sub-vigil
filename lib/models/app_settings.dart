import 'package:flutter/material.dart';

// Session-only preferences for the UI milestone. No billing or OS permissions.
class AppSettings extends ChangeNotifier {
  bool _isProPreview = false;
  bool _notificationsEnabled = true;
  bool _voiceInputEnabled = true;
  bool _followDeviceLanguage = false;
  int _reminderDays = 3;
  TimeOfDay _reminderTime = const TimeOfDay(hour: 9, minute: 0);

  bool get isProPreview => _isProPreview;
  bool get notificationsEnabled => _notificationsEnabled;
  bool get voiceInputEnabled => _voiceInputEnabled;
  bool get followDeviceLanguage => _followDeviceLanguage;
  int get reminderDays => _reminderDays;
  TimeOfDay get reminderTime => _reminderTime;

  void reset() {
    _isProPreview = false;
    _notificationsEnabled = true;
    _voiceInputEnabled = true;
    _followDeviceLanguage = false;
    _reminderDays = 3;
    _reminderTime = const TimeOfDay(hour: 9, minute: 0);
    notifyListeners();
  }

  void setProPreview(bool value) {
    if (_isProPreview == value) return;
    _isProPreview = value;
    notifyListeners();
  }

  void setNotificationsEnabled(bool value) {
    if (_notificationsEnabled == value) return;
    _notificationsEnabled = value;
    notifyListeners();
  }

  void setVoiceInputEnabled(bool value) {
    if (_voiceInputEnabled == value) return;
    _voiceInputEnabled = value;
    notifyListeners();
  }

  void setFollowDeviceLanguage(bool value) {
    if (_followDeviceLanguage == value) return;
    _followDeviceLanguage = value;
    notifyListeners();
  }

  void setReminderDefaults({required int days, required TimeOfDay time}) {
    _reminderDays = days;
    _reminderTime = time;
    notifyListeners();
  }
}
