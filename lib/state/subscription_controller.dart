import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:sub_vigil/data/subscription_repository.dart';
import 'package:sub_vigil/models/subscription.dart';
import 'package:sub_vigil/models/subscription_draft.dart';

class SubscriptionController extends ChangeNotifier {
  final SubscriptionRepository _repository;
  late final StreamSubscription<List<Subscription>> _subscription;

  List<Subscription> _subscriptions = const [];
  bool _isLoading = true;
  Object? _error;
  bool _disposed = false;

  SubscriptionController(this._repository) {
    _subscription = _repository.watchSubscriptions().listen(
      _receiveSubscriptions,
      onError: _receiveError,
    );
  }

  List<Subscription> get subscriptions => _subscriptions;
  bool get isLoading => _isLoading;
  Object? get error => _error;

  Future<Subscription> addSubscription(SubscriptionDraft draft) {
    return _repository.addSubscription(draft);
  }

  Future<void> updateSubscription(Subscription subscription) {
    return _repository.updateSubscription(subscription);
  }

  Future<void> deleteSubscription(String subscriptionId) {
    return _repository.deleteSubscription(subscriptionId);
  }

  void _receiveSubscriptions(List<Subscription> subscriptions) {
    if (_disposed) return;
    _subscriptions = List.unmodifiable(subscriptions);
    _isLoading = false;
    _error = null;
    notifyListeners();
  }

  void _receiveError(Object error) {
    if (_disposed) return;
    _isLoading = false;
    _error = error;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_subscription.cancel());
    super.dispose();
  }
}
