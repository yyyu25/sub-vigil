import 'dart:io';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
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
    expect(rules, contains('data.reminderDays >= 0'));
    expect(rules, contains('data.reminderDays <= 365'));
  });

  test('a signed-in user cannot write another user subscription', () async {
    final auth = MockFirebaseAuth(
      signedIn: true,
      mockUser: MockUser(uid: 'user-a'),
    );

    final firestore = FakeFirebaseFirestore(
      securityRules: _ownerOnlyRules,
      authObject: auth.authForFakeFirestore,
    );

    await expectLater(
      firestore.doc('users/user-a/subscriptions/subscription-1').set({
        'serviceName': 'Netflix',
      }),
      completes,
    );

    await expectLater(
      firestore.doc('users/user-b/subscriptions/subscription-1').set({
        'serviceName': 'Netflix',
      }),
      throwsException,
    );
  });
}

const _ownerOnlyRules = '''
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{uid}/subscriptions/{subscriptionId} {
      allow read, write: if request.auth != null
        && request.auth.uid == uid;
    }
  }
}
''';
