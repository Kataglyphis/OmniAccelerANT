import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/SpeechToTextPage/speech_to_text_page.dart';
import 'package:omni_accelerant/app_target.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/speech/speech_clip.dart';
import 'package:record/record.dart';

import 'support/image_page_app.dart';

const String _transcriptText =
    'Dies ist ein Test und ich finde C++ ziemlich kompliziert.';

/// Records nothing: it grants or refuses the microphone, and hands back [clip] when stopped.
class _FakeRecorder implements SpeechClipRecorder {
  _FakeRecorder({this.permission = true});

  final bool permission;
  final String clip = '/clips/speech-1.wav';
  final List<String> calls = <String>[];

  @override
  Future<bool> hasPermission() async => permission;

  @override
  Future<void> start() async => calls.add('start');

  @override
  Future<String?> stop() async {
    calls.add('stop');
    return clip;
  }

  @override
  Future<void> dispose() async => calls.add('dispose');
}

final AppLocalizations _en = lookupAppLocalizations(const Locale('en'));

void main() {
  test('speech to text runs on the Linux desktop only', () {
    expect(
      speechToTextAvailableFor(AppTarget.desktop, TargetPlatform.linux),
      isTrue,
    );
    expect(
      speechToTextAvailableFor(AppTarget.desktop, TargetPlatform.windows),
      isFalse,
    );
    expect(
      speechToTextAvailableFor(AppTarget.web, TargetPlatform.linux),
      isFalse,
    );
    expect(
      speechToTextAvailableFor(AppTarget.board, TargetPlatform.linux),
      isFalse,
    );
    expect(
      speechToTextAvailableFor(AppTarget.mobile, TargetPlatform.android),
      isFalse,
    );
  });

  test('the clip is 16 kHz, mono, 16-bit WAV', () {
    expect(speechClipConfig.encoder, AudioEncoder.wav);
    expect(speechClipConfig.sampleRate, 16000);
    expect(speechClipConfig.numChannels, 1);
  });

  testWidgets('records a clip, stops, and shows the transcript', (
    WidgetTester tester,
  ) async {
    final recorder = _FakeRecorder();
    final transcribed = <String>[];
    await pumpImagePage(
      tester,
      (appAttributes, footer) => SpeechToTextPage(
        appAttributes: appAttributes,
        footer: footer,
        recorder: recorder,
        transcribe: (path) async {
          transcribed.add(path);
          return _transcriptText;
        },
      ),
    );
    expect(find.text(_en.speechToTextRecord), findsOneWidget);

    await tester.tap(find.byKey(const Key('speech-record')));
    await tester.pump();
    expect(recorder.calls, ['start']);
    expect(find.byKey(const Key('speech-status')), findsOneWidget);
    expect(find.text(_en.speechToTextStop), findsOneWidget);

    await tester.tap(find.byKey(const Key('speech-record')));
    await tester.pumpAndSettle();
    expect(recorder.calls, ['start', 'stop']);
    expect(transcribed, ['/clips/speech-1.wav']);
    expect(find.byKey(const Key('speech-transcript')), findsOneWidget);
    expect(find.text(_transcriptText), findsOneWidget);
    expect(find.text(_en.speechToTextRecord), findsOneWidget);
  });

  testWidgets('a failed transcription shows the error and records again', (
    WidgetTester tester,
  ) async {
    await pumpImagePage(
      tester,
      (appAttributes, footer) => SpeechToTextPage(
        appAttributes: appAttributes,
        footer: footer,
        recorder: _FakeRecorder(),
        transcribe: (path) async => throw StateError('the model did not load'),
      ),
    );
    await tester.tap(find.byKey(const Key('speech-record')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('speech-record')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('speech-error')), findsOneWidget);
    expect(find.textContaining('the model did not load'), findsOneWidget);
    expect(find.byKey(const Key('speech-transcript')), findsNothing);
    expect(find.text(_en.speechToTextRecord), findsOneWidget);
  });

  testWidgets('without a microphone nothing starts and the page says so', (
    WidgetTester tester,
  ) async {
    final recorder = _FakeRecorder(permission: false);
    await pumpImagePage(
      tester,
      (appAttributes, footer) => SpeechToTextPage(
        appAttributes: appAttributes,
        footer: footer,
        recorder: recorder,
        transcribe: (path) async => _transcriptText,
      ),
    );
    await tester.tap(find.byKey(const Key('speech-record')));
    await tester.pumpAndSettle();

    expect(recorder.calls, isEmpty);
    expect(find.text(_en.speechToTextNoMicrophone), findsOneWidget);
    expect(find.byKey(const Key('speech-status')), findsNothing);
  });
}
