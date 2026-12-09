// The clip recorder behind the speech page: the record package gets the 16 kHz WAV config and a new clip file in the
// temporary directory, and a clip that is already gone is no error.
@TestOn('vm')
library;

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
  final String clip = '/clips/speech-1.wav';
  final List<(RecordConfig, String)> started = <(RecordConfig, String)>[];
  int stops = 0;
  bool disposed = false;

  @override
  Future<bool> hasPermission({bool request = true}) async => permission;

  @override
  Future<void> start(RecordConfig config, {required String path}) async {
    started.add((config, path));
  }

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

  test('stop returns the file the recorder wrote, and dispose releases the recorder', () async {
    final _FakeAudioRecorder recorder = _FakeAudioRecorder();
    final RecordPackageClipRecorder clips = RecordPackageClipRecorder(
      recorder: recorder,
    );

    expect(await clips.stop(), '/clips/speech-1.wav');
    await clips.dispose();

    expect(recorder.stops, 1);
    expect(recorder.disposed, isTrue);
  });

  test('deleting a clip that is already gone is no error', () async {
    await expectLater(
      deleteSpeechClip('${tempDir.path}/never-written.wav'),
      completes,
    );
  });
}
