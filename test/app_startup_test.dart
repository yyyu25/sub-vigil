import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sub_vigil/startup/app_startup.dart';
import 'package:sub_vigil/startup/splash_screen.dart';

Widget _app({VoidCallback? onPressed}) => MaterialApp(
  home: Scaffold(
    body: Center(
      child: TextButton(onPressed: onPressed, child: const Text('App action')),
    ),
  ),
);

void main() {
  testWidgets('intro starts only after the first frame is actually visible', (
    tester,
  ) async {
    final visible = Completer<void>();
    await tester.pumpWidget(
      AppStartup(
        initialize: () async {},
        createApp: _app,
        firstFrameReady: visible.future,
      ),
    );
    await tester.pump(const Duration(seconds: 3));
    expect(find.byType(SplashScreen), findsOneWidget);
    visible.complete();
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.byType(SplashScreen), findsNothing);
  });

  testWidgets(
    'initializes during the intro and blocks interaction until reveal',
    (tester) async {
      final ready = Completer<void>();
      var initialized = 0;
      var created = 0;
      var taps = 0;
      await tester.pumpWidget(
        AppStartup(
          initialize: () {
            initialized++;
            return ready.future;
          },
          createApp: () {
            created++;
            return _app(onPressed: () => taps++);
          },
        ),
      );
      expect(initialized, 1);
      await tester.pump(const Duration(milliseconds: 350));
      expect(created, 0);
      ready.complete();
      await tester.pump();
      expect(created, 1);
      expect(find.byType(SplashScreen), findsOneWidget);
      await tester.tap(find.text('App action'), warnIfMissed: false);
      expect(taps, 0);
      await tester.pumpAndSettle();
      expect(find.byType(SplashScreen), findsNothing);
      await tester.tap(find.text('App action'));
      expect(taps, 1);
      expect(created, 1);
    },
  );

  testWidgets('waits for slow initialization after the animation ends', (
    tester,
  ) async {
    final ready = Completer<void>();
    await tester.pumpWidget(
      AppStartup(initialize: () => ready.future, createApp: _app),
    );
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('App action'), findsNothing);
    ready.complete();
    await tester.pumpAndSettle();
    expect(find.byType(SplashScreen), findsNothing);
    expect(find.text('App action'), findsOneWidget);
  });

  testWidgets('failed initialization offers retry and then opens the app', (
    tester,
  ) async {
    var attempts = 0;
    await tester.pumpWidget(
      AppStartup(
        initialize: () async {
          if (++attempts == 1) throw StateError('offline');
        },
        createApp: _app,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Try again'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(attempts, 2);
    expect(find.byType(SplashScreen), findsNothing);
    expect(find.text('App action'), findsOneWidget);
  });

  testWidgets('reduced motion skips the timed intro', (tester) async {
    final start = tester.binding.clock.now();
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: AppStartup(initialize: () async {}, createApp: _app),
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 10));
    expect(find.byType(SplashScreen), findsNothing);
    expect(
      tester.binding.clock.now().difference(start),
      lessThan(const Duration(milliseconds: 300)),
    );
  });

  testWidgets('warm resume keeps the app and does not replay the intro', (
    tester,
  ) async {
    var attempts = 0;
    await tester.pumpWidget(
      AppStartup(
        initialize: () async {
          attempts++;
        },
        createApp: _app,
      ),
    );
    await tester.pumpAndSettle();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(attempts, 1);
    expect(find.byType(SplashScreen), findsNothing);
  });

  testWidgets(
    'large text fits landscape and a disposed startup ignores completion',
    (tester) async {
      tester.view.physicalSize = const Size(640, 320);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final ready = Completer<void>();
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: AppStartup(initialize: () => ready.future, createApp: _app),
        ),
      );
      await tester.pump(const Duration(milliseconds: 800));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      ready.complete();
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );
}
