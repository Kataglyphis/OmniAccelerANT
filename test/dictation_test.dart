// The microphone of the text field, without a page: what a press does in each state, and that a voice stays nowhere.
@TestOn('vm')
library;

import 'dart:async';
import 'dart:io';
import 'dart:ui' show AppExitResponse;

import 'package:anthology/Widgets/Chat/chat_input.dart' show ChatDraft;
import 'package:flutter_rust_bridge/flutter_rust_bridge.dart'
    show AnyhowException;
import 'package:flutter_test/flutter_test.dart';
import 'package:omni_accelerant/src/rust/api/text_models.dart';
import 'package:omni_accelerant/src/speech/dictation.dart';
import 'package:omni_accelerant/src/speech/speech_clip.dart';

import 'support/fake_speech.dart';

void main() {
  final TestWidgetsFlutterBinding binding =
      TestWidgetsFlutterBinding.ensureInitialized();

  late FakeSpeech speech;
  late ChatDraft draft;
  late Dictation dictation;
  late List<DictationState> seen;
  bool closed = false;

  void close() {
    closed = true;
    dictation.dispose();
    draft.dispose();
  }

  setUp(() {
    speech = FakeSpeech();
    draft = ChatDraft();
    seen = <DictationState>[];
    closed = false;
    dictation = speech.over(draft);
    dictation.addListener(() => seen.add(dictation.state));
  });
  tearDown(() {
    if (!closed) close();
  });

  /// Every answer that waits for nothing has arrived.
  Future<void> settle() => pumpEventQueue();

  test('a press listens, the next one puts the words at the cursor', () async {
    draft.text.text = 'Sag mir: ';
    await dictation.press();
    expect(dictation.state, DictationState.listening);
    expect(speech.log, <String>['start']);

    await dictation.press();
    expect(speech.log, <String>['start', 'stop', 'write /clips/speech-1.wav']);
    expect(draft.text.text, 'Sag mir: Wann endet mein Vertrag?');
    expect(seen, <DictationState>[
      DictationState.starting,
      DictationState.listening,
      DictationState.writing,
      DictationState.idle,
    ]);
  });

  testWidgets('a microphone that somebody forgot ends by itself', (
    tester,
  ) async {
    await dictation.press();
    await tester.pump(const Duration(minutes: 4, seconds: 59));
    expect(dictation.state, DictationState.listening);
    await tester.pump(const Duration(seconds: 2));
    expect(dictation.state, DictationState.idle);
    expect(draft.text.text, 'Wann endet mein Vertrag?');

    // The next one has its whole time, though the one before it ended early.
    await dictation.press();
    await tester.pump(const Duration(minutes: 4));
    await dictation.press();
    await dictation.press();
    await tester.pump(const Duration(minutes: 4));
    expect(dictation.state, DictationState.listening);
    close();
  });

  test('a silent clip says so and leaves the field alone', () async {
    speech.words = '  ';
    draft.text.text = 'typed';
    await dictation.press();
    await dictation.press();
    expect(dictation.state, DictationState.nothingHeard);
    expect(draft.text.text, 'typed');
  });

  test('without the permission nothing records', () async {
    speech.allowed = false;
    await dictation.press();
    expect(dictation.state, DictationState.notAllowed);
    expect(speech.log, isEmpty);
  });

  for (final (String words, DictationState state)
      in const <(String, DictationState)>[
        ('No input device.', DictationState.noMicrophone),
        (
          'parecord exited (1): Connection refused',
          DictationState.noMicrophone,
        ),
        ('Cannot run parecord: No such file', DictationState.noProgram),
        ('ffmpeg exited (1): disk full', DictationState.failed),
      ]) {
    test('"$words" is ${state.name}, and the next press tries again', () async {
      speech.refusal = SpeechClipFailure.of(words);
      await dictation.press();
      expect((dictation.state, dictation.detail), (state, words));
      speech.refusal = null;
      await dictation.press();
      expect(dictation.state, DictationState.listening);
      expect(dictation.detail, isNull);
    });
  }

  test('a clip the core cannot read tells the core\'s own words', () async {
    speech.failure = AnyhowException('no fmt chunk');
    await dictation.press();
    await dictation.press();
    expect(dictation.state, DictationState.failed);
    expect(dictation.detail, 'no fmt chunk');
    expect(draft.text.text, isEmpty);
  });

  test('a take without a file is a microphone that gave nothing', () async {
    speech.clip = null;
    await dictation.press();
    await dictation.press();
    expect(dictation.state, DictationState.noMicrophone);
    expect(speech.log, <String>['start', 'stop']);
  });

  group('without the speech model', () {
    setUp(() => speech.installed = false);

    test('a press offers the download and touches no microphone', () async {
      await dictation.press();
      expect(dictation.state, DictationState.modelMissing);
      expect(speech.log, isEmpty);
      dictation.dismiss();
      expect(dictation.state, DictationState.idle);
    });

    test('it comes on request, and then waits for a press', () async {
      await dictation.press();
      dictation.fetchModel();
      speech.progress(5000000);
      await settle();
      expect(dictation.state, DictationState.modelComing);
      expect(dictation.fetched, 5000000);
      await dictation.press();
      dictation.fetchModel();
      expect(speech.log, <String>['download'], reason: 'one is enough');

      speech.done();
      await settle();
      expect(dictation.state, DictationState.modelReady);
      expect(speech.log, <String>['download']);
      await dictation.press();
      expect(dictation.state, DictationState.listening);
    });

    test('a stopped download goes back to the offer', () async {
      await dictation.press();
      dictation
        ..fetchModel()
        ..stopFetching();
      await settle();
      expect(dictation.state, DictationState.modelMissing);
    });

    test('a failed download keeps its reason until the next one', () async {
      await dictation.press();
      dictation.fetchModel();
      speech.downloadFails(TextModelFailureKind.unreachable);
      await settle();
      expect(dictation.state, DictationState.modelFailed);
      expect(dictation.downloadFailure, TextModelFailureKind.unreachable);
      expect(dictation.detail, 'why: unreachable');

      dictation.fetchModel();
      speech.coming!.addError(AnyhowException('the core gave up'));
      await settle();
      expect(dictation.state, DictationState.modelFailed);
      expect(dictation.downloadFailure, isNull);
      expect(dictation.detail, 'the core gave up');
    });

    test('a download that only ends is a failed one', () async {
      await dictation.press();
      dictation.fetchModel();
      await speech.coming!.close();
      await settle();
      expect(dictation.state, DictationState.modelFailed);
    });
  });

  group('a microphone that goes away', () {
    final SpeechClipFailure gone = SpeechClipFailure.of('No input device.');

    test('keeps what was said before', () async {
      await dictation.press();
      speech.lose(gone);
      await settle();
      expect(draft.text.text, 'Wann endet mein Vertrag?');
      expect(dictation.state, DictationState.noMicrophone);
    });

    test('is the reason, even when nothing can be written down', () async {
      for (final Object? failure in <Object?>[null, StateError('no samples')]) {
        speech
          ..words = ''
          ..failure = failure;
        await dictation.press();
        speech.lose(gone);
        await settle();
        expect(dictation.state, DictationState.noMicrophone);
        expect(dictation.detail, 'No input device.');
      }
    });

    test('before the start is through, too', () async {
      speech.startWaits = Completer<void>();
      unawaited(dictation.press());
      await settle();
      speech.lose(gone);
      speech.startWaits!.complete();
      await settle();
      expect(dictation.state, DictationState.noMicrophone);
      expect(speech.log, <String>['start', 'cancel']);
    });
  });

  test('a press while it starts or writes changes nothing', () async {
    speech
      ..startWaits = Completer<void>()
      ..writeWaits = Completer<void>();
    unawaited(dictation.press());
    await settle();
    await dictation.press();
    expect(speech.log, <String>['start']);
    speech.startWaits!.complete();
    await settle();
    unawaited(dictation.press());
    await settle();
    expect(dictation.state, DictationState.writing);
    await dictation.press();
    expect(speech.log, <String>['start', 'stop', 'write /clips/speech-1.wav']);
    speech.writeWaits!.complete();
    await settle();
    expect(dictation.state, DictationState.idle);
  });

  test('a page that goes away while it starts records nothing', () async {
    speech.startWaits = Completer<void>();
    unawaited(dictation.press());
    await settle();
    await dictation.finish();
    speech.startWaits!.complete();
    await settle();
    expect(speech.log, <String>['start', 'cancel']);
    expect(dictation.state, DictationState.idle);
  });

  test('typing takes the last word away, but no running take', () async {
    speech.allowed = false;
    await dictation.press();
    draft.text.selection = draft.text.selection;
    expect(dictation.state, DictationState.notAllowed);
    draft.text.text = 'I type';
    expect(dictation.state, DictationState.idle);

    speech.allowed = true;
    await dictation.press();
    draft.text.text = 'I type on';
    expect(dictation.state, DictationState.listening);
  });

  group('the end of the page', () {
    test('ends a running take and removes it', () async {
      await dictation.press();
      close();
      await settle();
      expect(speech.log, <String>['start', 'cancel', 'dispose']);
      await dictation.finish();
      expect(speech.log, hasLength(3));
    });

    test('ends one that only starts', () async {
      speech.startWaits = Completer<void>();
      unawaited(dictation.press());
      await settle();
      close();
      await settle();
      expect(speech.log, <String>['start']);
      speech.startWaits!.complete();
      await settle();
      expect(speech.log.sublist(speech.log.length - 2), <String>[
        'cancel',
        'dispose',
      ]);
    });

    test('drops the words that come later, and a download', () async {
      speech.writeWaits = Completer<void>();
      await dictation.press();
      unawaited(dictation.press());
      await settle();
      closed = true;
      dictation.dispose();
      speech.writeWaits!.complete();
      await settle();
      expect(draft.text.text, isEmpty);
      draft.dispose();

      final FakeSpeech other = FakeSpeech(installed: false);
      final ChatDraft text = ChatDraft();
      final Dictation fetching = other.over(text);
      await fetching.press();
      fetching
        ..fetchModel()
        ..dispose();
      text.dispose();
      expect(other.log, <String>['download', 'stop the download']);
    });
  });

  group('when the app closes, no recording stays', () {
    test('of a running take', () async {
      await dictation.press();
      expect(await binding.handleRequestAppExit(), AppExitResponse.exit);
      expect(speech.log, <String>['start', 'cancel']);
    });

    test('that is being written down', () async {
      final Directory dir = await Directory.systemTemp.createTemp('speech-');
      addTearDown(() => dir.delete(recursive: true));
      final File clip = File('${dir.path}/speech-1.wav')..writeAsStringSync('');
      speech
        ..clip = clip.path
        ..writeWaits = Completer<void>();
      await dictation.press();
      unawaited(dictation.press());
      await settle();
      await binding.handleRequestAppExit();
      expect(clip.existsSync(), isFalse);
      speech.writeWaits!.complete();
      await settle();
    });
  });
}
