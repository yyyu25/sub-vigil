import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:go_router/go_router.dart';
import 'package:sub_vigil/auth/auth_controller.dart';
import 'package:sub_vigil/auth/auth_service.dart';
import 'package:sub_vigil/data/firestore_subscription_repository.dart';
import 'package:sub_vigil/data/reminder_defaults_repository.dart';
import 'package:sub_vigil/firebase_options.dart';
import 'package:sub_vigil/models/app_settings.dart';
import 'package:sub_vigil/navigation/app_router.dart';
import 'package:sub_vigil/notifications/push_client.dart';
import 'package:sub_vigil/notifications/push_controller.dart';
import 'package:sub_vigil/notifications/reminder_device_repository.dart';
import 'package:sub_vigil/startup/app_startup.dart';
import 'package:sub_vigil/state/subscription_session.dart';
import 'package:sub_vigil/voice/voice_recognizer.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    AppStartup(
      firstFrameReady: WidgetsBinding.instance.waitUntilFirstFrameRasterized,
      initialize: () async {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
      },
      createApp: () => MyApp(
        pushClient: FirebasePushClient(),
        reminderDevices: FirestoreReminderDeviceRepository(),
        reminderRepository: FirestoreReminderDefaultsRepository(),
        subscriptionRepositoryBuilder: (uid) =>
            FirestoreSubscriptionRepository(uid: uid),
      ),
    ),
  );
}

class MyApp extends StatefulWidget {
  final AuthService? authService;
  final PushClient? pushClient;
  final ReminderDefaultsRepository? reminderRepository;
  final VoiceRecognizer? voiceRecognizer;
  final ReminderDeviceRepository? reminderDevices;
  final SubscriptionRepositoryBuilder? subscriptionRepositoryBuilder;

  const MyApp({
    super.key,
    this.authService,
    this.pushClient,
    this.reminderRepository,
    this.voiceRecognizer,
    this.reminderDevices,
    this.subscriptionRepositoryBuilder,
  });

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final AppSettings _settings;
  final _navigatorKey = GlobalKey<NavigatorState>();
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  late final AuthController _auth;
  late final GoRouter _router;
  late final VoiceRecognizer _voiceRecognizer;
  SubscriptionSession? _subscriptionSession;
  PushController? _push;
  StreamSubscription<RemoteMessage>? _foregroundMessages;
  StreamSubscription<RemoteMessage>? _openedMessages;
  bool _pendingNotificationOpen = false;
  String? _pendingNotificationUid;
  String? _previousUid;

  @override
  void initState() {
    super.initState();
    _settings = AppSettings(reminderRepository: widget.reminderRepository);
    _voiceRecognizer = widget.voiceRecognizer ?? DeviceVoiceRecognizer();
    _auth = AuthController(
      widget.authService ?? FirebaseAuthService(),
      beforeSignOut: () async => _push?.prepareSignOut(),
    );
    final repositoryBuilder = widget.subscriptionRepositoryBuilder;
    if (repositoryBuilder != null) {
      _subscriptionSession = SubscriptionSession(repositoryBuilder);
    }
    final pushClient = widget.pushClient;
    if (pushClient != null) {
      _push = PushController(pushClient, devices: widget.reminderDevices)
        ..addListener(_handlePushChange);
      _settings.setNotificationsEnabled(false);
    }
    _auth.addListener(_handleAccountChange);
    _router = createAppRouter(
      settings: _settings,
      auth: _auth,
      subscriptionSession: _subscriptionSession,
      navigatorKey: _navigatorKey,
      push: _push,
      voiceRecognizer: _voiceRecognizer,
    );
    if (pushClient != null) {
      _foregroundMessages = pushClient.foregroundMessages.listen(_showPush);
      _openedMessages = pushClient.openedMessages.listen(
        _queueNotificationOpen,
      );
      unawaited(_readInitialMessage(pushClient));
    }
  }

  void _handleAccountChange() {
    if (_auth.uid == _previousUid) return;
    if (_previousUid != null) {
      _pendingNotificationOpen = false;
      _messengerKey.currentState?.clearSnackBars();
    }
    _previousUid = _auth.uid;
    _push?.setUser(_auth.uid);
    _subscriptionSession?.updateUid(_auth.uid);
    // Dismiss private overlays and clear session preferences on account changes.
    _navigatorKey.currentState?.popUntil((route) => route is PageRoute);
    _settings.resetForAccount(_auth.uid);
    _handlePushChange();
  }

  void _handlePushChange() {
    final push = _push;
    if (push == null) return;
    _settings.setNotificationsEnabled(push.enabled);
    if (!push.enabled && !push.busy) {
      _pendingNotificationOpen = false;
    }
    _openPendingNotification();
  }

  Future<void> _readInitialMessage(PushClient client) async {
    try {
      final message = await client.getInitialMessage();
      if (mounted && message != null) _queueNotificationOpen(message);
    } catch (_) {
      // A launch-notification error should not block opening the app.
    }
  }

  void _queueNotificationOpen(RemoteMessage message) {
    if (message.notification == null ||
        (_push?.enabled != true && _push?.busy != true)) {
      return;
    }
    _pendingNotificationOpen = true;
    _pendingNotificationUid = message.data['uid'];
    _openPendingNotification();
  }

  void _openPendingNotification() {
    final uid = _auth.uid;
    if (!_pendingNotificationOpen || uid == null || _push?.enabled != true) {
      return;
    }
    _pendingNotificationOpen = false;
    if (_pendingNotificationUid != null && _pendingNotificationUid != uid) {
      _pendingNotificationUid = null;
      return;
    }
    _pendingNotificationUid = null;
    final binding = WidgetsBinding.instance;
    binding.addPostFrameCallback((_) {
      if (mounted && _auth.uid == uid && _push?.enabled == true) {
        _router.go(AppRoutes.subscriptions);
      }
    });
    binding.ensureVisualUpdate();
  }

  void _showPush(RemoteMessage message) {
    final uid = _auth.uid;
    final notification = message.notification;
    if (!mounted ||
        uid == null ||
        _push?.enabled != true ||
        notification == null) {
      return;
    }
    if (message.data['uid'] != null && message.data['uid'] != uid) return;
    final title = notification.title ?? 'SubVigil';
    final body = notification.body;
    final text = body == null || body.isEmpty ? title : '$title\n$body';
    final messenger = _messengerKey.currentState;
    messenger?.hideCurrentSnackBar();
    messenger?.showSnackBar(
      SnackBar(
        content: Text(text, maxLines: 3, overflow: TextOverflow.ellipsis),
        action: SnackBarAction(
          label: 'View',
          onPressed: () {
            if (_auth.uid == uid && _push?.enabled == true) {
              _router.go(AppRoutes.subscriptions);
            }
          },
        ),
      ),
    );
  }

  @override
  void dispose() {
    unawaited(_voiceRecognizer.cancel().catchError((Object _) {}));
    unawaited(_foregroundMessages?.cancel());
    unawaited(_openedMessages?.cancel());
    _push?.dispose();
    _router.dispose();
    _auth.removeListener(_handleAccountChange);
    _subscriptionSession?.dispose();
    _auth.dispose();
    _settings.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'SubVigil',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: _messengerKey,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2857D9)),
        scaffoldBackgroundColor: const Color(0xFFF5F8FF),
      ),
      routerConfig: _router,
    );
  }
}
