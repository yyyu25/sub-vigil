import 'package:flutter/material.dart';
import 'package:sub_vigil/voice/voice_recognizer.dart';
import 'package:sub_vigil/voice/voice_session.dart';
import 'package:sub_vigil/widgets/subscription_form_widgets.dart';

class VoiceInputSheet extends StatefulWidget {
  final VoiceRecognizer recognizer;
  const VoiceInputSheet({super.key, required this.recognizer});
  @override
  State<VoiceInputSheet> createState() => _VoiceInputSheetState();
}

class _VoiceInputSheetState extends State<VoiceInputSheet> {
  final _reviewController = TextEditingController();
  final _reviewForm = GlobalKey<FormState>();
  late final VoiceSession _session;
  String _lastWords = '';

  @override
  void initState() {
    super.initState();
    _session = VoiceSession(widget.recognizer)..addListener(_updateWords);
  }

  void _updateWords() {
    if (_lastWords != _session.words) {
      _lastWords = _session.words;
      _reviewController.text = _lastWords;
    }
  }

  @override
  void dispose() {
    _session.dispose();
    _reviewController.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    _reviewController.clear();
    _lastWords = '';
    await _session.start();
  }

  @override
  Widget build(BuildContext context) => PopScope<String>(
    onPopInvokedWithResult: (didPop, _) {
      if (didPop) _session.cancel();
    },
    child: ListenableBuilder(
      listenable: _session,
      builder: (context, _) => FormSheet(
        title: _session.step == VoiceStep.review
            ? 'Review name'
            : 'Voice input',
        children: [
          const Text(
            'SubVigil does not store audio. Your device’s speech service may process it online.',
            style: TextStyle(color: formMuted, fontSize: 12),
          ),
          ...switch (_session.step) {
            VoiceStep.introduction => [
              _heading('Add a name with your voice'),
              const Text(
                'Say a service name, then review it before it fills the form.',
              ),
              const Text(
                'Microphone access is requested when you start. Uses your device’s speech language.',
                style: TextStyle(color: formMuted, fontSize: 12),
              ),
              FormButton('Start listening', onPressed: _start),
              _typeInstead(),
            ],
            VoiceStep.starting => [
              const Center(child: CircularProgressIndicator()),
              _heading('Preparing microphone…'),
              _typeInstead(),
            ],
            VoiceStep.listening => [
              const Center(
                child: CircleAvatar(
                  radius: 36,
                  backgroundColor: Color(0xFFEAF1FF),
                  child: Icon(Icons.mic, size: 32, color: formBlue),
                ),
              ),
              Center(child: _heading('Listening…')),
              Center(
                child: Text(
                  _session.words.isEmpty
                      ? 'Say a service name, such as Amazon Fresh.'
                      : _session.words,
                ),
              ),
              const Center(child: FormIcon('audio-lines')),
              const Text(
                'You can review and correct the name before using it.',
              ),
              FormButton('Stop and review', onPressed: _session.stop),
              _typeInstead(),
            ],
            VoiceStep.processing => [
              const Center(child: CircularProgressIndicator()),
              _heading('Finishing recognition…'),
              _typeInstead(),
            ],
            VoiceStep.review => [
              _heading('Did we get that right?'),
              Form(
                key: _reviewForm,
                child: FieldLabel(
                  'Recognized name',
                  child: TextFormField(
                    key: const Key('voice-review'),
                    controller: _reviewController,
                    maxLength: 80,
                    textCapitalization: TextCapitalization.words,
                    decoration: formDecoration().copyWith(counterText: ''),
                    validator: (value) {
                      final name = (value ?? '').trim();
                      if (name.isEmpty) return 'Enter a service name.';
                      if (name.length > 80) {
                        return 'Use 80 characters or fewer.';
                      }
                      return null;
                    },
                  ),
                ),
              ),
              const Text(
                'Only the service name will be filled. Add the price and '
                'billing details yourself.',
                style: TextStyle(color: formMuted, fontSize: 12),
              ),
              FormButton(
                'Use this name',
                onPressed: () {
                  if (_reviewForm.currentState!.validate()) {
                    Navigator.pop(context, _reviewController.text.trim());
                  }
                },
              ),
              TextButton(onPressed: _start, child: const Text('Try again')),
            ],
            VoiceStep.fallback => [
              _heading('You can always type instead'),
              Semantics(
                liveRegion: true,
                child: Text(_session.error ?? 'Try again or type instead.'),
              ),
              _typeInstead(),
              TextButton(
                onPressed: _start,
                child: const Text('Try voice again'),
              ),
            ],
          },
        ],
      ),
    ),
  );

  Widget _heading(String text) => Text(
    text,
    style: const TextStyle(
      fontSize: 20,
      fontWeight: FontWeight.w600,
      color: formInk,
    ),
  );

  Widget _typeInstead() => TextButton(
    onPressed: () => Navigator.pop(context, ''),
    child: const Text('Type instead'),
  );
}
