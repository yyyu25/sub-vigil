import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:sub_vigil/data/subscription_firestore_mapper.dart';
import 'package:sub_vigil/models/subscription.dart';
import 'package:sub_vigil/models/subscription_draft.dart';
import 'package:sub_vigil/data/subscription_repository.dart';

class FirestoreSubscriptionRepository implements SubscriptionRepository {
  final FirebaseFirestore _firestore;
  final String uid;

  FirestoreSubscriptionRepository({
    FirebaseFirestore? firestore,
    required this.uid,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _subscriptions =>
      _firestore.collection('users').doc(uid).collection('subscriptions');

  @override
  Stream<List<Subscription>> watchSubscriptions() {
    return _subscriptions.snapshots().map((snapshot) {
      final subscriptions = snapshot.docs
          .map(
            (document) => SubscriptionFirestoreMapper.fromMap(
              id: document.id,
              data: document.data(),
            ),
          )
          .toList();

      subscriptions.sort((first, second) {
        final dateComparison = first.nextPayment.compareTo(second.nextPayment);

        if (dateComparison != 0) {
          return dateComparison;
        }

        return first.serviceName.toLowerCase().compareTo(
          second.serviceName.toLowerCase(),
        );
      });

      return List.unmodifiable(subscriptions);
    });
  }

  @override
  Future<Subscription> addSubscription(SubscriptionDraft draft) async {
    final document = _subscriptions.doc();

    await document.set({
      'serviceName': draft.serviceName,
      'category': draft.category,
      'amountMinor': draft.amountMinor,
      'currencyCode': draft.currencyCode,
      'billingCycle': draft.billingCycle.name,
      'nextPayment': Timestamp.fromDate(draft.nextPayment),
      'trialEnds': draft.trialEnds == null
          ? null
          : Timestamp.fromDate(draft.trialEnds!),
      'reminderDays': draft.reminderDays,
      'status': draft.status.name,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    final snapshot = await document.get();
    final data = snapshot.data();

    if (data == null) {
      throw StateError('The saved subscription could not be read.');
    }

    return SubscriptionFirestoreMapper.fromMap(id: snapshot.id, data: data);
  }

  @override
  Future<void> updateSubscription(Subscription subscription) async {
    await _subscriptions.doc(subscription.id).update({
      'serviceName': subscription.serviceName,
      'category': subscription.category,
      'amountMinor': subscription.amountMinor,
      'currencyCode': subscription.currencyCode,
      'billingCycle': subscription.billingCycle.name,
      'nextPayment': Timestamp.fromDate(subscription.nextPayment),
      'trialEnds': subscription.trialEnds == null
          ? null
          : Timestamp.fromDate(subscription.trialEnds!),
      'reminderDays': subscription.reminderDays,
      'status': subscription.status.name,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> deleteSubscription(String subscriptionId) async {
    await _subscriptions.doc(subscriptionId).delete();
  }
}
