import 'package:flutter/material.dart';
import 'package:sub_vigil/widgets/subscription_form_widgets.dart';

enum _VoiceStep { introduction, listening, review, fallback }

// UI-only flow for this milestone. Never requests microphone permission.
class VoiceInputSheet extends StatefulWidget {
  const VoiceInputSheet({super.key});
  @override
  State<VoiceInputSheet> createState() => _VoiceInputSheetState();
}

class _VoiceInputSheetState extends State<VoiceInputSheet> {
  final _reviewController = TextEditingController(text: 'Amazon Fresh');
  _VoiceStep _step = _VoiceStep.introduction;

  @override
  void dispose() {
    _reviewController.dispose();
    super.dispose();
  }

  void _goTo(_VoiceStep step) => setState(() => _step = step);

  @override
  Widget build(BuildContext context) => FormSheet(
    title: _step == _VoiceStep.review ? 'Review name' : 'Voice input',
    children: [
      const Text(
        'UI preview only - no audio is recorded.',
        style: TextStyle(color: formBlue, fontSize: 12),
      ),
      ...switch (_step) {
        _VoiceStep.introduction => [
          _heading('Add a name with your voice'),
          const Text(
            'Say a service name, then review it before it fills the form.',
          ),
          const Text(
            'This preview uses an editable example. Microphone integration '
            'will be added in the sensor milestone.',
            style: TextStyle(color: formMuted, fontSize: 12),
          ),
          FormButton('Continue', onPressed: () => _goTo(_VoiceStep.listening)),
          _typeInstead(),
        ],
        _VoiceStep.listening => [
          const Center(
            child: CircleAvatar(
              radius: 36,
              backgroundColor: Color(0xFFEAF1FF),
              child: Icon(Icons.mic, size: 32, color: formBlue),
            ),
          ),
          Center(child: _heading('Listening…')),
          const Center(child: Text('Say “Amazon Fresh”')),
          const Center(child: FormIcon('audio-lines')),
          const Text('You can review and correct the example name next.'),
          FormButton('Finish', onPressed: () => _goTo(_VoiceStep.review)),
          TextButton(
            onPressed: () => _goTo(_VoiceStep.fallback),
            child: const Text('Can’t use the microphone?'),
          ),
        ],
        _VoiceStep.review => [
          _heading('Did we get that right?'),
          FieldLabel(
            'Example recognized name',
            child: TextField(
              controller: _reviewController,
              maxLength: 80,
              decoration: formDecoration().copyWith(counterText: ''),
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
              final name = _reviewController.text.trim();
              if (name.isNotEmpty) Navigator.pop(context, name);
            },
          ),
          TextButton(
            onPressed: () => _goTo(_VoiceStep.listening),
            child: const Text('Try again'),
          ),
        ],
        _VoiceStep.fallback => [
          _heading('You can always type instead'),
          const Text(
            'If microphone permission is off or speech isn’t recognized, '
            'enter the service name with your keyboard.',
          ),
          _typeInstead(),
          TextButton(
            onPressed: () => _goTo(_VoiceStep.listening),
            child: const Text('Try voice again'),
          ),
        ],
      },
    ],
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
