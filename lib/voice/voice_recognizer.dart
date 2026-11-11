import 'package:speech_to_text/speech_to_text.dart';

abstract interface class VoiceRecognizer {
  Future<bool> initialize({
    required void Function(String status) onStatus,
    required void Function(String code) onError,
  });
  Future<bool> hasPermission();
  Future<void> listen(void Function(String words, bool isFinal) onResult);
  Future<void> stop();
  Future<void> cancel();
}

class DeviceVoiceRecognizer implements VoiceRecognizer {
  // The speech plugin is a singleton, so keep its callback forwarding in one place.
  static final _instance = DeviceVoiceRecognizer._();
  factory DeviceVoiceRecognizer() => _instance;
  DeviceVoiceRecognizer._();

  final _speech = SpeechToText();
  void Function(String)? _onStatus;
  void Function(String)? _onError;

  @override
  Future<bool> initialize({
    required void Function(String status) onStatus,
    required void Function(String code) onError,
  }) {
    // The plugin initializes once. Forward callbacks to the current voice sheet.
    _onStatus = onStatus;
    _onError = onError;
    return _speech.initialize(
      onStatus: (status) => _onStatus?.call(status),
      onError: (error) => _onError?.call(error.errorMsg),
      options: [SpeechToText.androidNoBluetooth],
    );
  }

  @override
  Future<bool> hasPermission() => _speech.hasPermission;

  @override
  Future<void> listen(
    void Function(String words, bool isFinal) onResult,
  ) async {
    await _speech.listen(
      onResult: (result) =>
          onResult(result.recognizedWords, result.finalResult),
      listenOptions: SpeechListenOptions(
        listenMode: ListenMode.dictation,
        partialResults: true,
        cancelOnError: true,
        listenFor: const Duration(seconds: 15),
        pauseFor: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Future<void> stop() => _speech.stop();

  @override
  Future<void> cancel() {
    _onStatus = null;
    _onError = null;
    return _speech.cancel();
  }
}
