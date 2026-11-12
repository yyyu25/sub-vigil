import 'dart:async';

import 'package:flutter/material.dart';
import 'package:sub_vigil/startup/splash_screen.dart';

// Start Firebase while the animation plays. The real app can restore auth and
// process a notification behind the splash without losing its destination.
class AppStartup extends StatefulWidget {
  final Future<void> Function() initialize;
  final Widget Function() createApp;
  final Future<void>? firstFrameReady;

  const AppStartup({
    super.key,
    required this.initialize,
    required this.createApp,
    this.firstFrameReady,
  });

  @override
  State<AppStartup> createState() => _AppStartupState();
}

class _AppStartupState extends State<AppStartup> {
  Widget? _app;
  bool _loading = false;
  bool _failed = false;
  bool _animationFinished = false;
  bool _dismissed = false;

  @override
  void initState() {
    super.initState();
    unawaited(_start());
  }

  Future<void> _start() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      await widget.initialize();
      if (!mounted) return;
      final app = widget.createApp();
      setState(() => _app = app);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ready = _app != null && _animationFinished;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return Stack(
      textDirection: TextDirection.ltr,
      fit: StackFit.expand,
      children: [
        if (_app != null)
          ExcludeSemantics(
            excluding: !_dismissed,
            child: ExcludeFocus(
              excluding: !_dismissed,
              child: IgnorePointer(ignoring: !_dismissed, child: _app),
            ),
          ),
        if (!_dismissed)
          AnimatedOpacity(
            key: const ValueKey('startup-overlay'),
            opacity: ready ? 0 : 1,
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 200),
            onEnd: () {
              if (!ready) return;
              // A zero-duration accessibility transition can finish in build.
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) setState(() => _dismissed = true);
              });
            },
            child: MaterialApp(
              title: 'SubVigil',
              debugShowCheckedModeBanner: false,
              theme: ThemeData(
                useMaterial3: true,
                colorScheme: ColorScheme.fromSeed(seedColor: splashBlue),
                scaffoldBackgroundColor: splashBackground,
              ),
              home: SplashScreen(
                firstFrameReady: widget.firstFrameReady,
                loading: _loading,
                failed: _failed,
                onRetry: () => unawaited(_start()),
                onAnimationFinished: () {
                  setState(() => _animationFinished = true);
                },
              ),
            ),
          ),
      ],
    );
  }
}
