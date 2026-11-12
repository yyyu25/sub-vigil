import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const splashBackground = Color(0xFFF5F8FF);
const splashBlue = Color(0xFF2857D9);
const _ink = Color(0xFF142644);
const _muted = Color(0xFF64748B);

class SplashScreen extends StatefulWidget {
  final bool loading;
  final bool failed;
  final VoidCallback onRetry;
  final VoidCallback onAnimationFinished;
  final Future<void>? firstFrameReady;

  const SplashScreen({
    super.key,
    required this.loading,
    required this.failed,
    required this.onRetry,
    required this.onAnimationFinished,
    this.firstFrameReady,
  });

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _started = false;
  bool _notified = false;

  @override
  void initState() {
    super.initState();
    _controller =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 1800),
        )..addStatusListener((status) {
          if (status != AnimationStatus.completed || _notified) return;
          _notified = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) widget.onAnimationFinished();
          });
        });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else if (!_started) {
      _playWhenVisible();
    }
    _started = true;
  }

  Future<void> _playWhenVisible() async {
    // Android keeps its system launch layer until the first Flutter frame.
    // Starting earlier can hide the card sequence behind that layer.
    if (widget.firstFrameReady != null) await widget.firstFrameReady;
    if (mounted && !_notified) _controller.forward();
  }

  double _phase(double start, double end, [Curve curve = Curves.easeOut]) =>
      Interval(start, end, curve: curve).transform(_controller.value);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: splashBackground,
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: splashBackground,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: splashBackground,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: AnimatedBuilder(
                      animation: _controller,
                      builder: (context, _) {
                        final brand = _phase(.56, .84);
                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ExcludeSemantics(
                              child: SizedBox(
                                height: constraints.maxHeight < 420 ? 120 : 214,
                                width: math.min(244, constraints.maxWidth - 48),
                                child: FittedBox(
                                  child: MediaQuery.withNoTextScaling(
                                    child: _scene(),
                                  ),
                                ),
                              ),
                            ),
                            Opacity(
                              opacity: brand,
                              child: Transform.translate(
                                offset: Offset(0, (1 - brand) * 10),
                                child: const Text(
                                  'SubVigil',
                                  style: TextStyle(
                                    fontSize: 32,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: -.6,
                                    color: _ink,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Opacity(
                              opacity: _phase(.68, 1),
                              child: const Text(
                                'Every subscription. In sight.',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 13, color: _muted),
                              ),
                            ),
                            const SizedBox(height: 24),
                            if (widget.failed) ...[
                              const Text(
                                'Couldn’t start SubVigil. Please try again.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: _muted, fontSize: 13),
                              ),
                              TextButton(
                                onPressed: widget.loading
                                    ? null
                                    : widget.onRetry,
                                child: const Text('Try again'),
                              ),
                            ] else
                              SizedBox(
                                height: 44,
                                child: _controller.isCompleted && widget.loading
                                    ? const Center(
                                        child: SizedBox.square(
                                          dimension: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            semanticsLabel: 'Starting SubVigil',
                                          ),
                                        ),
                                      )
                                    : null,
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _scene() {
    final hero = _phase(.4, .72, Curves.easeOutBack);
    final bell = _phase(.65, .8, Curves.easeOutBack);
    final wiggle = _phase(.72, 1, Curves.linear);
    return SizedBox(
      width: 244,
      height: 214,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 184,
            height: 184,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [const Color(0xFFEAF1FF), splashBackground],
              ),
            ),
          ),
          _ticket(
            Icons.music_note_rounded,
            'Music',
            const Offset(-74, -42),
            -.26,
            0,
          ),
          _ticket(
            Icons.play_arrow_rounded,
            'Video',
            const Offset(76, -14),
            .23,
            .04,
          ),
          _ticket(
            Icons.cloud_outlined,
            'Cloud',
            const Offset(-46, 62),
            -.15,
            .08,
          ),
          Opacity(
            opacity: _phase(.4, .58),
            child: Transform.scale(
              scale: .65 + .35 * hero,
              child: SizedBox.square(
                dimension: 88,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEAF1FF),
                        borderRadius: BorderRadius.circular(26),
                      ),
                      child: const Icon(
                        Icons.event_available_rounded,
                        size: 44,
                        color: splashBlue,
                      ),
                    ),
                    Positioned(
                      top: -9,
                      right: -9,
                      child: Opacity(
                        opacity: _phase(.65, .78),
                        child: Transform.rotate(
                          angle:
                              math.sin(wiggle * math.pi * 4) *
                              (1 - wiggle) *
                              .24,
                          alignment: Alignment.topCenter,
                          child: Transform.scale(
                            scale: math.max(0, bell),
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: splashBlue,
                                border: Border.all(
                                  color: splashBackground,
                                  width: 3,
                                ),
                                borderRadius: BorderRadius.circular(13),
                              ),
                              child: const Icon(
                                Icons.notifications_rounded,
                                size: 18,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _ticket(
    IconData icon,
    String label,
    Offset start,
    double angle,
    double delay,
  ) {
    final enter = _phase(delay, .16 + delay);
    final gather = _phase(.3 + delay, .62 + delay, Curves.easeInOutCubic);
    return Opacity(
      opacity: enter * (1 - gather),
      child: Transform.translate(
        offset: start * (1 - gather),
        child: Transform.rotate(
          angle: angle * (1 - gather),
          child: Transform.scale(
            scale: (.9 + .1 * enter) * (1 - .5 * gather),
            child: Container(
              width: 68,
              height: 62,
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: const Color(0xFFDDE6F4)),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: _ink.withValues(alpha: .04),
                    blurRadius: 12,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 22, color: splashBlue),
                  const SizedBox(height: 3),
                  Text(
                    label,
                    style: const TextStyle(fontSize: 10, color: _muted),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
