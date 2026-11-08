import 'dart:async';

import 'package:flutter/material.dart';
import 'package:sub_vigil/data/reminder_defaults_repository.dart';
import 'package:sub_vigil/models/reminder_defaults.dart';

class AppSettings extends ChangeNotifier {
  final ReminderDefaultsRepository? _reminderRepository;
  String? _uid;
  int _accountVersion = 0;
  bool _isProPreview = false;
  bool _notificationsEnabled = true;
  bool _voiceInputEnabled = true;
  bool _followDeviceLanguage = false;
  ReminderDefaults _reminders = const ReminderDefaults();
  bool _loadingReminders = false;
  bool _savingReminders = false;
  bool _reminderLoadFailed = false;

  AppSettings({ReminderDefaultsRepository? reminderRepository})
    : _reminderRepository = reminderRepository;

  bool get isProPreview => _isProPreview;
  bool get notificationsEnabled => _notificationsEnabled;
  bool get voiceInputEnabled => _voiceInputEnabled;
  bool get followDeviceLanguage => _followDeviceLanguage;
  int get reminderDays => _reminders.days;
  TimeOfDay get reminderTime => _reminders.time;
  bool get loadingReminders => _loadingReminders;
  bool get savingReminders => _savingReminders;
  bool get reminderLoadFailed => _reminderLoadFailed;

  void resetForAccount(String? uid) {
    _uid = uid;
    _accountVersion++;
    _isProPreview = false;
    _notificationsEnabled = true;
    _voiceInputEnabled = true;
    _followDeviceLanguage = false;
    _reminders = const ReminderDefaults();
    _loadingReminders = false;
    _savingReminders = false;
    _reminderLoadFailed = false;
    if (uid != null && _reminderRepository != null) {
      unawaited(loadReminderDefaults());
    } else {
      notifyListeners();
    }
  }

  Future<void> loadReminderDefaults() async {
    final uid = _uid;
    final repository = _reminderRepository;
    if (uid == null ||
        repository == null ||
        _loadingReminders ||
        _savingReminders) {
      return;
    }

    final version = _accountVersion;
    _loadingReminders = true;
    _reminderLoadFailed = false;
    notifyListeners();
    try {
      final saved = await repository.load(uid);
      if (version == _accountVersion) {
        _reminders = saved ?? const ReminderDefaults();
      }
    } catch (_) {
      if (version == _accountVersion) _reminderLoadFailed = true;
    } finally {
      if (version == _accountVersion) {
        _loadingReminders = false;
        notifyListeners();
      }
    }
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

  Future<bool> saveReminderDefaults({
    required int days,
    required TimeOfDay time,
  }) async {
    final uid = _uid;
    final repository = _reminderRepository;
    if (_loadingReminders ||
        _savingReminders ||
        (repository != null && uid == null) ||
        !ReminderDefaults.supportedDays.contains(days)) {
      return false;
    }

    final version = _accountVersion;
    final defaults = ReminderDefaults(days: days, time: time);
    _savingReminders = true;
    notifyListeners();
    try {
      if (repository != null) await repository.save(uid!, defaults);
      if (version != _accountVersion) return false;
      _reminders = defaults;
      _reminderLoadFailed = false;
      return true;
    } catch (_) {
      return false;
    } finally {
      if (version == _accountVersion) {
        _savingReminders = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    // Ignore in-flight reads and writes from a previous account or app instance.
    _accountVersion++;
    super.dispose();
  }
}
