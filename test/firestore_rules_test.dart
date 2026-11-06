import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('production rules contain the owner-only subscription path', () {
    final rules = File('firestore.rules').readAsStringSync();

    expect(
      rules,
      contains('match /users/{uid}/subscriptions/{subscriptionId}'),
    );
    expect(rules, contains('request.auth.uid == uid'));
    expect(rules, contains('validSubscription(request.resource.data)'));
    expect(rules, contains('data.reminderDays in [1, 3, 7, 15, 30]'));
  });
}
