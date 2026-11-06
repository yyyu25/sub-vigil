import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sub_vigil/data/firestore_subscription_repository.dart';
import 'package:sub_vigil/models/subscription_draft.dart';
import 'package:sub_vigil/models/subscription.dart';

void main() {
  test('adds a subscription under the signed-in user', () async {
    final firestore = FakeFirebaseFirestore();
    final repository = FirestoreSubscriptionRepository(
      firestore: firestore,
      uid: 'user-a',
    );

    final draft = SubscriptionDraft(
      serviceName: 'Netflix',
      category: 'Entertainment',
      amountMinor: 1799,
      billingCycle: BillingCycle.monthly,
      nextPayment: DateTime(2026, 11, 6),
      trialEnds: null,
      reminderDays: 3,
    );

    final saved = await repository.addSubscription(draft);

    expect(saved.id, isNotEmpty);
    expect(saved.serviceName, 'Netflix');
    expect(saved.amountMinor, 1799);
    expect(saved.currencyCode, 'USD');
    expect(saved.status, SubscriptionStatus.active);

    final document = await firestore
        .collection('users')
        .doc('user-a')
        .collection('subscriptions')
        .doc(saved.id)
        .get();

    expect(document.exists, isTrue);
    expect(document.data()?['serviceName'], 'Netflix');
    expect(document.data()?['amountMinor'], 1799);
    expect(document.data()?['createdAt'], isA<Timestamp>());
    expect(document.data()?['updatedAt'], isA<Timestamp>());
  });
  test('watches subscriptions and receives newly added records', () async {
    final firestore = FakeFirebaseFirestore();
    final repository = FirestoreSubscriptionRepository(
      firestore: firestore,
      uid: 'user-a',
    );

    final nextNonEmptyList = repository.watchSubscriptions().firstWhere(
      (subscriptions) => subscriptions.isNotEmpty,
    );

    await repository.addSubscription(
      SubscriptionDraft(
        serviceName: 'Spotify',
        category: 'Music',
        amountMinor: 1199,
        billingCycle: BillingCycle.monthly,
        nextPayment: DateTime(2026, 11, 24),
        trialEnds: null,
        reminderDays: 3,
      ),
    );

    final subscriptions = await nextNonEmptyList;

    expect(subscriptions, hasLength(1));
    expect(subscriptions.single.serviceName, 'Spotify');
    expect(subscriptions.single.amountMinor, 1199);
  });

  test('updates an existing subscription without changing its id', () async {
    final firestore = FakeFirebaseFirestore();
    final repository = FirestoreSubscriptionRepository(
      firestore: firestore,
      uid: 'user-a',
    );

    final saved = await repository.addSubscription(
      SubscriptionDraft(
        serviceName: 'Netflix',
        category: 'Entertainment',
        amountMinor: 1799,
        billingCycle: BillingCycle.monthly,
        nextPayment: DateTime(2026, 11, 6),
        trialEnds: null,
        reminderDays: 3,
      ),
    );

    final updated = Subscription(
      id: saved.id,
      serviceName: saved.serviceName,
      category: saved.category,
      amountMinor: 2099,
      currencyCode: saved.currencyCode,
      billingCycle: saved.billingCycle,
      nextPayment: saved.nextPayment,
      trialEnds: saved.trialEnds,
      reminderDays: 7,
      status: saved.status,
      createdAt: saved.createdAt,
      updatedAt: saved.updatedAt,
    );

    await repository.updateSubscription(updated);

    final document = await firestore
        .collection('users')
        .doc('user-a')
        .collection('subscriptions')
        .doc(saved.id)
        .get();

    expect(document.exists, isTrue);
    expect(document.data()?['amountMinor'], 2099);
    expect(document.data()?['reminderDays'], 7);
    expect(document.data()?['createdAt'], isA<Timestamp>());
    expect(document.data()?['updatedAt'], isA<Timestamp>());
  });
  test('deletes only the selected subscription', () async {
    final firestore = FakeFirebaseFirestore();
    final repository = FirestoreSubscriptionRepository(
      firestore: firestore,
      uid: 'user-a',
    );

    final netflix = await repository.addSubscription(
      SubscriptionDraft(
        serviceName: 'Netflix',
        category: 'Entertainment',
        amountMinor: 1799,
        billingCycle: BillingCycle.monthly,
        nextPayment: DateTime(2026, 11, 6),
        trialEnds: null,
        reminderDays: 3,
      ),
    );

    final spotify = await repository.addSubscription(
      SubscriptionDraft(
        serviceName: 'Spotify',
        category: 'Music',
        amountMinor: 1199,
        billingCycle: BillingCycle.monthly,
        nextPayment: DateTime(2026, 11, 24),
        trialEnds: null,
        reminderDays: 3,
      ),
    );

    await repository.deleteSubscription(netflix.id);

    final netflixDocument = await firestore
        .collection('users')
        .doc('user-a')
        .collection('subscriptions')
        .doc(netflix.id)
        .get();

    final spotifyDocument = await firestore
        .collection('users')
        .doc('user-a')
        .collection('subscriptions')
        .doc(spotify.id)
        .get();

    expect(netflixDocument.exists, isFalse);
    expect(spotifyDocument.exists, isTrue);
  });
}
