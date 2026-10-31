import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:sub_vigil/models/app_settings.dart';
import 'package:sub_vigil/navigation/app_router.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final AppSettings _settings = AppSettings();
  late final GoRouter _router = createAppRouter(settings: _settings);

  @override
  void dispose() {
    _router.dispose();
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
