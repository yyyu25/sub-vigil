import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:sub_vigil/voice/voice_recognizer.dart';

enum VoiceStep {
  introduction,
  starting,
  listening,
  processing,
  review,
  fallback,
}

class VoiceSession extends ChangeNotifier with WidgetsBindingObserver {
  final VoiceRecognizer _recognizer;
  VoiceStep _step = VoiceStep.introduction;
  String _words = '';
  String? _error;
  int _attempt = 0;
  bool _disposed = false;
  bool _acceptResults = false;
  Timer? _timeout;

  VoiceSession(this._recognizer) {
    WidgetsBinding.instance.addObserver(this);
  }

  VoiceStep get step => _step;
  String get words => _words;
  String? get error => _error;

  bool _current(int attempt) => !_disposed && attempt == _attempt;

  Future<void> start() async {
    if (_disposed ||
        _step == VoiceStep.starting ||
        _step == VoiceStep.listening ||
        _step == VoiceStep.processing) {
      return;
    }
    final attempt = ++_attempt;
    _timeout?.cancel();
    _words = '';
    _error = null;
    _acceptResults = true;
    _step = VoiceStep.starting;
    notifyListeners();
    try {
      await _recognizer.cancel();
      if (!_current(attempt)) return;
      final available = await _recognizer.initialize(
        onStatus: (status) {
          if (!_current(attempt) || !_acceptResults) return;
          if (status == 'listening') {
            _step = VoiceStep.listening;
            notifyListeners();
          } else if (status == 'notListening') {
            _step = VoiceStep.processing;
            notifyListeners();
          } else if (status == 'done') {
            _finish();
          }
        },
        onError: (code) {
          if (_current(attempt) && _acceptResults) _fail(_messageFor(code));
        },
      );
      if (!_current(attempt) || !_acceptResults) return;
      if (!available) {
        final permitted = await _recognizer.hasPermission();
        if (!_current(attempt)) return;
        _fail(
          permitted
              ? 'Speech recognition is unavailable on this device. You can type instead.'
              : 'Microphone access is off. Allow it in Android Settings, or type instead.',
        );
        return;
      }
      await _recognizer.listen((words, isFinal) {
        if (!_current(attempt) || !_acceptResults) return;
        _words = words.trim();
        if (isFinal) {
          _finish();
        } else {
          notifyListeners();
        }
      });
      if (!_current(attempt) || !_acceptResults) return;
      if (_step == VoiceStep.starting) {
        _step = VoiceStep.listening;
        notifyListeners();
      }
      _timeout = Timer(const Duration(seconds: 20), () {
        if (_current(attempt) && _acceptResults) _finish();
      });
    } catch (_) {
      if (_current(attempt)) {
        _fail('Could not start voice input. Try again or type instead.');
      }
    }
  }

  Future<void> stop() async {
    if (_disposed || _step != VoiceStep.listening) return;
    final attempt = _attempt;
    _step = VoiceStep.processing;
    notifyListeners();
    try {
      // The plugin delivers final words after stop; its done status completes review.
      await _recognizer.stop();
    } catch (_) {
      if (_current(attempt)) _finish();
    }
  }

  void _finish() {
    _acceptResults = false;
    _timeout?.cancel();
    _step = _words.isEmpty ? VoiceStep.fallback : VoiceStep.review;
    _error = _words.isEmpty
        ? 'No speech was recognized. Try again or type instead.'
        : null;
    _cancelRecognizer();
    notifyListeners();
  }

  void _fail(String message) {
    _acceptResults = false;
    _timeout?.cancel();
    _error = message;
    _step = VoiceStep.fallback;
    _cancelRecognizer();
    notifyListeners();
  }

  String _messageFor(String code) => switch (code) {
    'error_permission' =>
      'Microphone access is off. Allow it in Android Settings, or type instead.',
    'error_network' || 'error_network_timeout' || 'error_server_disconnected' =>
      'The speech service could not connect. Check your connection or type instead.',
    'error_speech_timeout' ||
    'error_no_match' => 'No speech was recognized. Try again or type instead.',
    'error_language_not_supported' || 'error_language_unavailable' =>
      'Your speech language is unavailable. Check Android speech settings or type instead.',
    'error_busy' => 'The microphone is busy. Try again or type instead.',
    _ => 'Voice input could not finish. Try again or type instead.',
  };

  void _cancelRecognizer() {
    unawaited(_recognizer.cancel().catchError((Object _) {}));
  }

  void cancel() {
    _attempt++;
    _acceptResults = false;
    _timeout?.cancel();
    _cancelRecognizer();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final active =
        _step == VoiceStep.starting ||
        _step == VoiceStep.listening ||
        _step == VoiceStep.processing;
    // Permission prompts can temporarily make the app inactive before listening.
    if (active &&
        state != AppLifecycleState.resumed &&
        !(state == AppLifecycleState.inactive && _step == VoiceStep.starting)) {
      _attempt++;
      _fail(
        'Voice input stopped when you left the app. Try again or type instead.',
      );
    }
  }

  @override
  void dispose() {
    _disposed = true;
    cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
