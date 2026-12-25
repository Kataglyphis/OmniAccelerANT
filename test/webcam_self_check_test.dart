@TestOn('vm')
library;

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kataglyphis_native_inference/kataglyphis_native_inference.dart';
import 'package:omni_accelerant/src/boot/webcam_self_check.dart';
import 'package:omni_accelerant/src/rust/api/webcam.dart';
import 'package:omni_accelerant/src/rust/frb_generated.dart';

class _Webcam extends Fake implements RustLibApi {
  Stream<DetectionEvent> Function() session = () => const Stream.empty();
  WebcamStreamConfig? config;
  int stops = 0;

  @override
  double crateApiWebcamDefaultScoreThreshold() => 0.25;

  @override
  Stream<DetectionEvent> crateApiWebcamStartWebcamInference({
    required WebcamStreamConfig config,
  }) {
    this.config = config;
    return session();
  }

  @override
  void crateApiWebcamStopWebcamInference() => stops++;
}

DetectionEvent _event(String provider) => DetectionEvent(
  detections: const <DetectionBox>[],
  backend: 'ort',
  executionProvider: provider,
  model: 'detector.onnx',
  frameSequence: BigInt.one,
  inferenceMs: 3,
  fps: 30,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final _Webcam api = _Webcam();
  setUpAll(() => RustLib.initMock(api: api));

  int? texture = 7;
  int polls = 0;
  int pushedAfter = 2;
  setUp(() {
    texture = 7;
    polls = 0;
    pushedAfter = 2;
    api.stops = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(NativeInferenceChannel.channel, (
          MethodCall call,
        ) async {
          if (call.method == 'create') return texture;
          if (call.method == 'hasPushedFrame') return ++polls >= pushedAfter;
          return null;
        });
  });

  const Duration poll = Duration(milliseconds: 1);

  test(
    'reports the first event once a frame reached the texture, then stops',
    () async {
      api.session = () => Stream<DetectionEvent>.value(_event('cuda'));
      final ran = await runWebcamCheck(poll: poll);
      expect((ran.backend, ran.executionProvider), ('ort', 'cuda'));
      expect(polls, 2);
      expect(api.stops, 1);
      final WebcamStreamConfig config = api.config!;
      expect(
        (config.useTestSource, config.modelPath, config.textureId),
        (true, '', 7),
      );
      expect(config.classes, isEmpty);
      expect(config.scoreThreshold, 0.25);
    },
  );

  test('a plugin without a texture fails before a session starts', () async {
    texture = null;
    api.config = null;
    await expectLater(runWebcamCheck(poll: poll), throwsStateError);
    expect(api.config, isNull);
  });

  test('a session that fails or ends without an event fails', () async {
    api.session = () => Stream<DetectionEvent>.error(StateError('no model'));
    await expectLater(runWebcamCheck(poll: poll), throwsStateError);
    api.session = () => const Stream<DetectionEvent>.empty();
    await expectLater(
      runWebcamCheck(poll: poll),
      throwsA(
        isA<StateError>().having(
          (StateError e) => e.message,
          'message',
          contains('before its first detection event'),
        ),
      ),
    );
    expect(api.stops, 2);
  });

  test('a session whose frames never reach the texture fails', () async {
    pushedAfter = 1 << 30;
    api.session = () => Stream<DetectionEvent>.value(_event('cpu'));
    await expectLater(
      runWebcamCheck(timeout: const Duration(milliseconds: 20), poll: poll),
      throwsA(
        isA<StateError>().having(
          (StateError e) => e.message,
          'message',
          contains('knt_push_frame'),
        ),
      ),
    );
    expect(api.stops, 1);
  });

  test(
    'the command reports the provider, or the error, and its exit code',
    () async {
      final List<(String, Map<String, Object?>)> reports =
          <(String, Map<String, Object?>)>[];
      void write(String path, Map<String, Object?> report) =>
          reports.add((path, report));
      final (String message, int code) = await webcamCheckCommand(
        '/w.json',
        init: () async {},
        writeReport: write,
        check: () async => (backend: 'ort', executionProvider: 'migraphx'),
      );
      expect(code, 0);
      expect(message, endsWith('ort on migraphx.'));
      expect(reports.single.$1, '/w.json');
      expect(reports.single.$2, <String, Object?>{
        'backend': 'ort',
        'execution_provider': 'migraphx',
      });
      final (String failed, int failedCode) = await webcamCheckCommand(
        '/w.json',
        init: () async => throw StateError('no core'),
        writeReport: write,
      );
      expect(
        (failed, failedCode),
        ('Webcam check failed: Bad state: no core', 1),
      );
      expect(reports.last.$2, <String, Object?>{'error': 'Bad state: no core'});
    },
  );

  test('a session without any event times out', () async {
    final StreamController<DetectionEvent> silent =
        StreamController<DetectionEvent>();
    api.session = () => silent.stream;
    await expectLater(
      runWebcamCheck(timeout: const Duration(milliseconds: 20), poll: poll),
      throwsA(isA<TimeoutException>()),
    );
    await silent.close();
  });
}
