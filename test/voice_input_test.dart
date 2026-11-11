import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sub_vigil/widgets/voice_input_sheet.dart';

import 'helpers/fake_voice_recognizer.dart';

Future<void> openVoice(
  WidgetTester tester,
  FakeVoiceRecognizer recognizer, {
  void Function(String?)? onComplete,
}) async {
  tester.view.physicalSize = const Size(412, 892);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              final name = await showModalBottomSheet<String>(
                context: context,
                isScrollControlled: true,
                useSafeArea: true,
                builder: (_) => VoiceInputSheet(recognizer: recognizer),
              );
              onComplete?.call(name);
            },
            child: const Text('Open voice'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open voice'));
  await tester.pumpAndSettle();
}

Future<void> start(WidgetTester tester) async {
  await tester.tap(find.text('Start listening'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'permission is requested only after Start, and denial allows typing',
    (tester) async {
      final recognizer = FakeVoiceRecognizer()
        ..available = false
        ..permitted = false;
      String? result;
      await openVoice(tester, recognizer, onComplete: (name) => result = name);
      expect(recognizer.initializeCalls, 0);
      await start(tester);
      expect(find.textContaining('Microphone access is off'), findsOneWidget);
      expect(recognizer.listenCalls, 0);
      await tester.tap(find.text('Type instead'));
      await tester.pumpAndSettle();
      expect(result, '');
    },
  );

  testWidgets('unavailable speech service provides a usable fallback', (
    tester,
  ) async {
    final recognizer = FakeVoiceRecognizer()..available = false;
    await openVoice(tester, recognizer);
    await start(tester);
    expect(
      find.textContaining('Speech recognition is unavailable'),
      findsOneWidget,
    );
    expect(recognizer.listenCalls, 0);
  });

  testWidgets(
    'partial results wait for Stop, and empty corrections cannot be applied',
    (tester) async {
      final recognizer = FakeVoiceRecognizer();
      await openVoice(tester, recognizer);
      await start(tester);
      recognizer.words('Apple Music');
      await tester.pumpAndSettle();
      expect(find.text('Listening…'), findsOneWidget);
      expect(find.text('Use this name'), findsNothing);
      await tester.tap(find.text('Stop and review'));
      await tester.pumpAndSettle();
      expect(recognizer.stopCalls, 1);
      expect(find.text('Recognized name'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('voice-review')), '   ');
      await tester.tap(find.text('Use this name'));
      await tester.pumpAndSettle();
      expect(find.text('Enter a service name.'), findsOneWidget);
    },
  );

  testWidgets('no-match errors can be retried with new words', (tester) async {
    final recognizer = FakeVoiceRecognizer();
    await openVoice(tester, recognizer);
    await start(tester);
    recognizer.error('error_no_match');
    await tester.pumpAndSettle();
    expect(find.textContaining('No speech was recognized'), findsOneWidget);
    await tester.tap(find.text('Try voice again'));
    await tester.pumpAndSettle();
    recognizer.words('Netflix', finalResult: true);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextFormField>(find.byKey(const Key('voice-review')))
          .controller!
          .text,
      'Netflix',
    );
  });

  testWidgets('dismissing a listening sheet cancels and ignores late results', (
    tester,
  ) async {
    final recognizer = FakeVoiceRecognizer();
    String? result;
    await openVoice(tester, recognizer, onComplete: (name) => result = name);
    await start(tester);
    final before = recognizer.cancelCalls;
    await tester.tap(find.byTooltip('Dismiss'));
    await tester.pumpAndSettle();
    expect(recognizer.cancelCalls, greaterThan(before));
    recognizer.words('Late result', finalResult: true);
    await tester.pumpAndSettle();
    expect(result, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'dismissal during permission setup cannot start recording later',
    (tester) async {
      final recognizer = FakeVoiceRecognizer()
        ..initialization = Completer<bool>();
      await openVoice(tester, recognizer);
      await tester.tap(find.text('Start listening'));
      await tester.pump();
      await tester.tap(find.byTooltip('Dismiss'));
      await tester.pump(const Duration(seconds: 1));
      recognizer.initialization!.complete(true);
      await tester.pumpAndSettle();
      expect(recognizer.listenCalls, 0);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'leaving the app stops recognition without automatically restarting',
    (tester) async {
      final recognizer = FakeVoiceRecognizer();
      await openVoice(tester, recognizer);
      await start(tester);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Voice input stopped when you left the app'),
        findsOneWidget,
      );
      expect(recognizer.listenCalls, 1);
      expect(recognizer.cancelCalls, greaterThan(1));
    },
  );
}
