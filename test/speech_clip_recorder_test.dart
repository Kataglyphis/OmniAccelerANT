// Dictation needs 16 kHz WAV clips, hears of a clip that ends by itself, and a clip that is already gone is no error.
@TestOn('vm')
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omni_accelerant/src/speech/speech_clip.dart';
import 'package:omni_accelerant/src/speech/speech_clip_file.dart';
import 'package:record/record.dart';

/// The record package's recorder: it grants or refuses the microphone, records what it is started with, and answers
/// [clip] when stopped.
class _FakeAudioRecorder extends Fake implements AudioRecorder {
  _FakeAudioRecorder({this.permission = true});

  final bool permission;
  final List<(RecordConfig, String)> started = <(RecordConfig, String)>[];
  final StreamController<RecordState> states =
      StreamController<RecordState>.broadcast();
  final StreamController<RecordStop> ends =
      StreamController<RecordStop>.broadcast();
  String? clip = '/clips/speech-1.wav';
  PlatformException? refusal;
  int stops = 0;
  int cancels = 0;
  bool disposed = false;

  @override
  Stream<RecordState> onStateChanged() => states.stream;

  @override
  Stream<RecordStop> onStopped() => ends.stream;

  @override
  Future<bool> hasPermission({bool request = true}) async => permission;

  @override
  Future<void> start(RecordConfig config, {required String path}) async {
    if (refusal case final PlatformException refusal) throw refusal;
    started.add((config, path));
  }

  @override
  Future<void> cancel() async => cancels += 1;

  @override
  Future<String?> stop() async {
    stops += 1;
    return clip;
  }

  @override
  Future<void> dispose() async {
    disposed = true;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const MethodChannel pathProvider = MethodChannel(
    'plugins.flutter.io/path_provider',
  );
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('speech-clip-');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProvider, (call) async => tempDir.path);
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProvider, null);
    await tempDir.delete(recursive: true);
  });

  test('the microphone answer comes from the recorder', () async {
    final RecordPackageClipRecorder granted = RecordPackageClipRecorder(
      recorder: _FakeAudioRecorder(),
    );
    final RecordPackageClipRecorder refused = RecordPackageClipRecorder(
      recorder: _FakeAudioRecorder(permission: false),
    );

    expect(await granted.hasPermission(), isTrue);
    expect(await refused.hasPermission(), isFalse);
  });

  test('a clip starts with the 16 kHz mono WAV config, in a new file in the temporary directory', () async {
    final _FakeAudioRecorder recorder = _FakeAudioRecorder();

    await RecordPackageClipRecorder(recorder: recorder).start();

    expect(recorder.started, hasLength(1));
    final (RecordConfig config, String path) = recorder.started.single;
    expect(config, same(speechClipConfig));
    expect(path, startsWith('${tempDir.path}/speech-'));
    expect(path, endsWith('.wav'));
  });

  test('the clip is 16 kHz, mono, 16-bit WAV', () {
    expect(speechClipConfig.encoder, AudioEncoder.wav);
    expect(speechClipConfig.sampleRate, 16000);
    expect(speechClipConfig.numChannels, 1);
  });

  test('a refused start says what is missing', () async {
    final _FakeAudioRecorder recorder = _FakeAudioRecorder();
    final RecordPackageClipRecorder clips = RecordPackageClipRecorder(
      recorder: recorder,
    );
    for (final (String words, SpeechClipTrouble trouble)
        in const <(String, SpeechClipTrouble)>[
          ('No input device.', SpeechClipTrouble.noMicrophone),
          (
            'parecord exited (1): Connection failure',
            SpeechClipTrouble.noMicrophone,
          ),
          ('Cannot run ffmpeg: No such file', SpeechClipTrouble.noProgram),
          ('ffmpeg exited (1): No space left', SpeechClipTrouble.other),
        ]) {
      recorder.refusal = PlatformException(code: 'record', message: words);
      await expectLater(
        clips.start(),
        throwsA(
          isA<SpeechClipFailure>()
              .having((e) => e.trouble, 'trouble', trouble)
              .having((e) => '$e', 'words', words),
        ),
      );
    }
  });

  test('a clip that ends by itself is told, and still has its file', () async {
    final _FakeAudioRecorder recorder = _FakeAudioRecorder();
    final RecordPackageClipRecorder clips = RecordPackageClipRecorder(
      recorder: recorder,
    );
    final List<SpeechClipFailure> lost = <SpeechClipFailure>[];
    clips.whenLost(lost.add);

    recorder.states.add(RecordState.record);
    recorder.ends.add(
      const RecordStop(reason: RecordStopReason.stop, path: '/clips/mine.wav'),
    );
    await pumpEventQueue();
    expect(lost, isEmpty, reason: 'this app ended that one');

    recorder.states.add(RecordState.pause);
    await pumpEventQueue();
    expect(lost.single.trouble, SpeechClipTrouble.noMicrophone);

    recorder
      ..clip = null
      ..ends.add(
        const RecordStop(
          reason: RecordStopReason.error,
          path: '/clips/cut.wav',
          error: 'parecord exited (1): Connection terminated',
        ),
      );
    await pumpEventQueue();
    expect(lost.last.trouble, SpeechClipTrouble.noMicrophone);
    expect(await clips.stop(), '/clips/cut.wav');

    await clips.start();
    expect(await clips.stop(), isNull, reason: 'the cut clip was an older one');
    await clips.dispose();
    expect(recorder.states.hasListener, isFalse);
    expect(recorder.ends.hasListener, isFalse);
  });

  test('stop returns the file the recorder wrote, and dispose releases the recorder', () async {
    final _FakeAudioRecorder recorder = _FakeAudioRecorder();
    final RecordPackageClipRecorder clips = RecordPackageClipRecorder(
      recorder: recorder,
    );

    expect(await clips.stop(), '/clips/speech-1.wav');
    await clips.cancel();
    await clips.dispose();

    expect(recorder.stops, 1);
    expect(recorder.cancels, 1);
    expect(recorder.disposed, isTrue);
  });

  test('deleting a clip that is already gone is no error', () async {
    await expectLater(
      deleteSpeechClip('${tempDir.path}/never-written.wav'),
      completes,
    );
  });
}
