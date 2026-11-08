import 'package:firebase_messaging/firebase_messaging.dart';

abstract interface class PushClient {
  bool get autoInitEnabled;
  Future<bool> hasPermission();
  Future<bool> requestPermission();
  Future<void> setAutoInitEnabled(bool enabled);
  Future<String?> getToken();
  Future<void> deleteToken();
  Stream<String> get tokenRefresh;
  Stream<RemoteMessage> get foregroundMessages;
  Stream<RemoteMessage> get openedMessages;
  Future<RemoteMessage?> getInitialMessage();
}

class FirebasePushClient implements PushClient {
  final _messaging = FirebaseMessaging.instance;

  @override
  bool get autoInitEnabled => _messaging.isAutoInitEnabled;

  @override
  Future<bool> hasPermission() async =>
      (await _messaging.getNotificationSettings()).authorizationStatus ==
      AuthorizationStatus.authorized;

  @override
  Future<bool> requestPermission() async =>
      (await _messaging.requestPermission()).authorizationStatus ==
      AuthorizationStatus.authorized;

  @override
  Future<void> setAutoInitEnabled(bool enabled) =>
      _messaging.setAutoInitEnabled(enabled);

  @override
  Future<String?> getToken() => _messaging.getToken();

  @override
  Future<void> deleteToken() => _messaging.deleteToken();

  @override
  Stream<String> get tokenRefresh => _messaging.onTokenRefresh;

  @override
  Stream<RemoteMessage> get foregroundMessages => FirebaseMessaging.onMessage;

  @override
  Stream<RemoteMessage> get openedMessages =>
      FirebaseMessaging.onMessageOpenedApp;

  @override
  Future<RemoteMessage?> getInitialMessage() => _messaging.getInitialMessage();
}
