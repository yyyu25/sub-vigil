import 'package:sub_vigil/models/subscription.dart';
import 'package:sub_vigil/models/subscription_draft.dart';

abstract interface class SubscriptionRepository {
  Future<Subscription> addSubscription(SubscriptionDraft draft);

  Stream<List<Subscription>> watchSubscriptions();

  Future<void> updateSubscription(Subscription subscription);

  Future<void> deleteSubscription(String subscriptionId);
}
