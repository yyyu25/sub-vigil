import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:sub_vigil/data/reminder_defaults_repository.dart';
import 'package:sub_vigil/models/app_settings.dart';
import 'package:sub_vigil/models/reminder_defaults.dart';

void main() {
  test(
    'a late read cannot replace the next account’s reminder defaults',
    () async {
      final repository = _DelayedReminderRepository();
      final settings = AppSettings(reminderRepository: repository);
      addTearDown(settings.dispose);

      settings.resetForAccount('first');
      expect(settings.loadingReminders, isTrue);
      settings.resetForAccount('second');
      repository.second.complete(const ReminderDefaults(days: 15));
      await Future<void>.delayed(Duration.zero);
      expect(settings.reminderDays, 15);

      repository.first.complete(const ReminderDefaults(days: 7));
      await Future<void>.delayed(Duration.zero);
      expect(settings.reminderDays, 15);
      expect(settings.loadingReminders, isFalse);
      settings.resetForAccount(null);
      expect(settings.reminderDays, 3);
    },
  );
}

class _DelayedReminderRepository implements ReminderDefaultsRepository {
  final first = Completer<ReminderDefaults?>();
  final second = Completer<ReminderDefaults?>();

  @override
  Future<ReminderDefaults?> load(String uid) =>
      uid == 'first' ? first.future : second.future;

  @override
  Future<void> save(String uid, ReminderDefaults defaults) async {}
}
