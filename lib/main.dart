import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:go_router/go_router.dart';
import 'package:sub_vigil/auth/auth_controller.dart';
import 'package:sub_vigil/auth/auth_service.dart';
import 'package:sub_vigil/data/firestore_subscription_repository.dart';
import 'package:sub_vigil/firebase_options.dart';
import 'package:sub_vigil/models/app_settings.dart';
import 'package:sub_vigil/navigation/app_router.dart';
import 'package:sub_vigil/state/subscription_session.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(
    MyApp(
      subscriptionRepositoryBuilder: (uid) =>
          FirestoreSubscriptionRepository(uid: uid),
    ),
  );
}

class MyApp extends StatefulWidget {
  final AuthService? authService;
  final SubscriptionRepositoryBuilder? subscriptionRepositoryBuilder;

  const MyApp({
    super.key,
    this.authService,
    this.subscriptionRepositoryBuilder,
  });

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final AppSettings _settings = AppSettings();
  final _navigatorKey = GlobalKey<NavigatorState>();
  late final AuthController _auth;
  late final GoRouter _router;
  SubscriptionSession? _subscriptionSession;
  String? _previousUid;

  @override
  void initState() {
    super.initState();
    _auth = AuthController(widget.authService ?? FirebaseAuthService());
    final repositoryBuilder = widget.subscriptionRepositoryBuilder;
    if (repositoryBuilder != null) {
      _subscriptionSession = SubscriptionSession(repositoryBuilder);
    }
    _auth.addListener(_handleAccountChange);
    _router = createAppRouter(
      settings: _settings,
      auth: _auth,
      subscriptionSession: _subscriptionSession,
      navigatorKey: _navigatorKey,
    );
  }

  void _handleAccountChange() {
    if (_auth.uid == _previousUid) return;
    _previousUid = _auth.uid;
    _subscriptionSession?.updateUid(_auth.uid);
    // Dismiss private overlays and clear session preferences on account changes.
    _navigatorKey.currentState?.popUntil((route) => route is PageRoute);
    _settings.reset();
  }

  @override
  void dispose() {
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
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2857D9)),
        scaffoldBackgroundColor: const Color(0xFFF5F8FF),
      ),
      routerConfig: _router,
    );
  }
}
