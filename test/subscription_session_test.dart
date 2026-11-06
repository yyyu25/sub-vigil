import 'package:flutter_test/flutter_test.dart';
import 'package:sub_vigil/data/subscription_repository.dart';
import 'package:sub_vigil/models/subscription.dart';
import 'package:sub_vigil/models/subscription_draft.dart';
import 'package:sub_vigil/state/subscription_session.dart';

void main() {
  test('replaces and clears the controller when the UID changes', () {
    final createdFor = <String>[];
    final session = SubscriptionSession((uid) {
      createdFor.add(uid);
      return _EmptySubscriptionRepository();
    });

    session.updateUid('user-a');
    final userAController = session.controller;

    session.updateUid('user-a');
    expect(session.controller, same(userAController));

    session.updateUid('user-b');
    expect(session.controller, isNot(same(userAController)));

    session.updateUid(null);
    expect(session.controller, isNull);
    expect(createdFor, ['user-a', 'user-b']);

    session.dispose();
  });
}

class _EmptySubscriptionRepository implements SubscriptionRepository {
  @override
  Stream<List<Subscription>> watchSubscriptions() => const Stream.empty();

  @override
  Future<Subscription> addSubscription(SubscriptionDraft draft) {
    throw UnimplementedError();
  }

  @override
  Future<void> updateSubscription(Subscription subscription) {
    throw UnimplementedError();
  }

  @override
  Future<void> deleteSubscription(String subscriptionId) {
    throw UnimplementedError();
  }
}
