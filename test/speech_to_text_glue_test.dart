// The Dart glue around the bridge's speech call: the clip reaches the core with its language, and is removed afterwards.
@TestOn('vm')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:omni_accelerant/src/inference/native_speech_to_text.dart';
import 'package:omni_accelerant/src/rust/frb_generated.dart';

/// The bridge's speech call: records what it was given, then answers [transcript] or throws [failure].
class _FakeRustApi extends Fake implements RustLibApi {
  String transcript = '';
  Object? failure;
  final List<(String, String?)> calls = <(String, String?)>[];

  @override
  Future<String> crateApiSpeechTranscribeWav({
    required String path,
    String? language,
  }) async {
    calls.add((path, language));
    final Object? error = failure;
    if (error != null) throw error;
    return transcript;
  }
}

void main() {
  final _FakeRustApi api = _FakeRustApi();
  setUpAll(() => RustLib.initMock(api: api));
  setUp(() {
    api.calls.clear();
    api.transcript = '';
    api.failure = null;
  });

  Future<File> clipIn(Directory dir) async =>
      File('${dir.path}/speech-1.wav')
        ..writeAsBytesSync(<int>[0x52, 0x49, 0x46, 0x46]);

  test('the clip reaches the core with its language, and is removed after the answer', () async {
    final Directory dir = await Directory.systemTemp.createTemp('speech-');
    addTearDown(() => dir.delete(recursive: true));
    final File clip = await clipIn(dir);
    api.transcript = 'Dies ist ein Test';

    final String text = await transcribeSpeechClip(clip.path, language: 'de');

    expect(text, 'Dies ist ein Test');
    expect(api.calls, [(clip.path, 'de')]);
    expect(clip.existsSync(), isFalse);
  });

  test(
    'a failing transcription still removes the clip and reaches the caller',
    () async {
      final Directory dir = await Directory.systemTemp.createTemp('speech-');
      addTearDown(() => dir.delete(recursive: true));
      final File clip = await clipIn(dir);
      api.failure = StateError('the model did not load');

      await expectLater(
        transcribeSpeechClip(clip.path),
        throwsA(isA<StateError>()),
      );

      expect(api.calls, [(clip.path, null)]);
      expect(clip.existsSync(), isFalse);
    },
  );
}
