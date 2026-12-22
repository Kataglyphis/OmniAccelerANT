import 'package:anthology/Pages/Footer/footer.dart';
import 'package:anthology/Widgets/Status/status_widgets.dart';
import 'package:anthology/app_attributes.dart';
import 'package:material_ui/material_ui.dart';

import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_page_frame.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_start.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/inference/native_speech_to_text.dart';
import 'package:omni_accelerant/src/speech/speech_clip.dart';

export 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_page_frame.dart'
    show speechToTextAvailable, speechToTextAvailableFor, speechToTextRoute;

/// Speech to text on the desktop: a short clip from the microphone, transcribed by the Rust core on this computer.
class SpeechToTextPage extends StatefulWidget {
  const SpeechToTextPage({
    super.key,
    required this.appAttributes,
    required this.footer,
    this.recorder,
    this.transcribe,
  });

  final AppAttributes appAttributes;
  final Footer footer;

  /// Injected by widget tests; production records with the `record` package.
  final SpeechClipRecorder? recorder;

  /// Injected by widget tests; production is [transcribeSpeechClip].
  final Future<String> Function(String path)? transcribe;

  @override
  State<SpeechToTextPage> createState() => _SpeechToTextPageState();
}

enum _Phase { idle, recording, transcribing }

class _SpeechToTextPageState extends State<SpeechToTextPage> {
  late final SpeechClipRecorder _recorder =
      widget.recorder ?? RecordPackageClipRecorder();
  _Phase _phase = _Phase.idle;
  String? _transcript;
  String? _error;

  @override
  void dispose() {
    _recorder.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    final l10n = AppLocalizations.of(context)!;
    switch (_phase) {
      case _Phase.idle:
        await _start(l10n);
      case _Phase.recording:
        await _stopAndTranscribe(l10n);
      case _Phase.transcribing:
        return;
    }
  }

  Future<void> _start(AppLocalizations l10n) async {
    setState(() {
      _transcript = null;
      _error = null;
    });
    try {
      if (!await _recorder.hasPermission()) {
        if (mounted) setState(() => _error = l10n.speechToTextNoMicrophone);
        return;
      }
      await _recorder.start();
      if (mounted) setState(() => _phase = _Phase.recording);
    } on Object catch (e) {
      if (mounted) setState(() => _error = l10n.speechToTextFailed('$e'));
    }
  }

  Future<void> _stopAndTranscribe(AppLocalizations l10n) async {
    setState(() => _phase = _Phase.transcribing);
    String? transcript;
    String? error;
    try {
      final String? clip = await _recorder.stop();
      if (clip == null) throw StateError('no clip was recording');
      final transcribe =
          widget.transcribe ?? (String path) => transcribeSpeechClip(path);
      transcript = await transcribe(clip);
    } on Object catch (e) {
      error = l10n.speechToTextFailed('$e');
    }
    if (!mounted) return;
    setState(() {
      _phase = _Phase.idle;
      _transcript = transcript;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final bool recording = _phase == _Phase.recording;
    final bool busy = _phase == _Phase.transcribing;
    final String? transcript = _transcript;
    final String? error = _error;
    return AiPageFrame(
      footer: widget.footer,
      appAttributes: widget.appAttributes,
      children: <Widget>[
        const AiPageHeader(mode: AiMode.speech),
        if (error != null)
          StatusNotice.error(
            error,
            key: const Key('speech-error'),
            icon: Icons.error_outline,
          ),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
            child: AiStart(
              lines: <String>[if (transcript == null) l10n.speechToTextHint],
              children: <Widget>[
                if (transcript != null) ...<Widget>[
                  Text(
                    l10n.speechToTextTranscript,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  SelectableText(
                    key: const Key('speech-transcript'),
                    transcript.isEmpty ? l10n.speechToTextEmpty : transcript,
                    textAlign: TextAlign.center,
                  ),
                ],
                if (recording)
                  Text(
                    key: const Key('speech-status'),
                    l10n.speechToTextRecording,
                  ),
                FilledButton.icon(
                  key: const Key('speech-record'),
                  onPressed: busy ? null : _toggle,
                  icon: Icon(recording ? Icons.stop : Icons.mic),
                  label: Text(
                    busy
                        ? l10n.speechToTextTranscribing
                        : recording
                        ? l10n.speechToTextStop
                        : l10n.speechToTextRecord,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
