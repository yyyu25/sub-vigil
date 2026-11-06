import 'package:flutter/foundation.dart';
import 'package:sub_vigil/data/subscription_repository.dart';
import 'package:sub_vigil/state/subscription_controller.dart';

typedef SubscriptionRepositoryBuilder = SubscriptionRepository Function(
  String uid,
);

class SubscriptionSession extends ChangeNotifier {
  final SubscriptionRepositoryBuilder _repositoryBuilder;
  SubscriptionController? _controller;
  String? _uid;
  bool _disposed = false;

  SubscriptionSession(this._repositoryBuilder);

  SubscriptionController? get controller => _controller;

  void updateUid(String? uid) {
    if (_disposed || uid == _uid) return;

    _uid = uid;
    _controller?.dispose();
    _controller = uid == null
        ? null
        : SubscriptionController(_repositoryBuilder(uid));
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _controller?.dispose();
    _controller = null;
    super.dispose();
  }
}
