import 'dart:async';

import 'package:sub_vigil/voice/voice_recognizer.dart';

class FakeVoiceRecognizer implements VoiceRecognizer {
  bool available = true;
  bool permitted = true;
  Completer<bool>? initialization;
  int initializeCalls = 0;
  int listenCalls = 0;
  int cancelCalls = 0;
  int stopCalls = 0;
  void Function(String)? _status;
  void Function(String)? _error;
  void Function(String, bool)? _result;

  @override
  Future<bool> initialize({
    required void Function(String) onStatus,
    required void Function(String) onError,
  }) async {
    initializeCalls++;
    _status = onStatus;
    _error = onError;
    return initialization == null ? available : await initialization!.future;
  }

  @override
  Future<bool> hasPermission() async => permitted;

  @override
  Future<void> listen(void Function(String, bool) onResult) async {
    listenCalls++;
    _result = onResult;
    _status?.call('listening');
  }

  void words(String text, {bool finalResult = false}) =>
      _result?.call(text, finalResult);
  void error(String code) => _error?.call(code);
  void done() => _status?.call('done');

  @override
  Future<void> stop() async {
    stopCalls++;
    done();
  }

  @override
  Future<void> cancel() async {
    cancelCalls++;
  }
}
