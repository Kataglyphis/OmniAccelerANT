import 'package:anthology/Layout/ResponsiveDesign/single_page.dart';
import 'package:anthology/Pages/Footer/footer.dart';
import 'package:anthology/app_attributes.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:omni_accelerant/app_target.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/inference/native_speech_to_text.dart';
import 'package:omni_accelerant/src/speech/speech_clip.dart';

/// The speech page's route: off the rail, as the Images page is, and linked from the AI page.
const String speechToTextRoute = '/speechToText';

/// Whether [target] on [platform] runs speech to text. Linux comes first; Windows, the browser and Android follow once each is verified.
bool speechToTextAvailableFor(AppTarget target, TargetPlatform platform) =>
    target == AppTarget.desktop && platform == TargetPlatform.linux;

/// Whether this build runs the speech page; elsewhere it has neither a route nor a link.
bool speechToTextAvailable() =>
    speechToTextAvailableFor(currentAppTarget, defaultTargetPlatform);

/// The way to the speech page from the AI page; absent where the page cannot run.
class SpeechToTextLink extends StatelessWidget {
  const SpeechToTextLink({super.key});

  @override
  Widget build(BuildContext context) => !speechToTextAvailable()
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Align(
            child: OutlinedButton.icon(
              key: const Key('speech-to-text-link'),
              onPressed: () => context.go(speechToTextRoute),
              icon: const Icon(Icons.mic_none),
              label: Text(AppLocalizations.of(context)!.speechToTextOpen),
            ),
          ),
        );
}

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
    return SinglePage(
      footer: widget.footer,
      appAttributes: widget.appAttributes,
      showMediumSizeLayout: widget.appAttributes.showMediumSizeLayout,
      showLargeSizeLayout: widget.appAttributes.showLargeSizeLayout,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.speechToTextTitle,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(l10n.speechToTextHint),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FilledButton.icon(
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
                  ),
                  if (recording) ...[
                    const SizedBox(height: 8),
                    Text(
                      key: const Key('speech-status'),
                      l10n.speechToTextRecording,
                    ),
                  ],
                  if (error != null) ...[
                    const SizedBox(height: 8),
                    Text(key: const Key('speech-error'), error),
                  ],
                  if (transcript != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      l10n.speechToTextTranscript,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      key: const Key('speech-transcript'),
                      transcript.isEmpty ? l10n.speechToTextEmpty : transcript,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
