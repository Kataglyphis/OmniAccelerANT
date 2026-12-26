// TP-W5.3: the Android Stream page's detector loop, with the plugin and the Rust core replaced.

import 'dart:async';
import 'dart:ui' show Rect, Size;

import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kataglyphis_native_inference/kataglyphis_native_inference.dart';
import 'package:omni_accelerant/Pages/StreamPage/android_frame_detection.dart';
import 'package:omni_accelerant/src/camera_view/detection_overlay.dart';
import 'package:omni_accelerant/src/camera_view/detection_settings.dart';
import 'package:omni_accelerant/src/profiling/profiling_recorder.dart';
import 'package:omni_accelerant/src/rust/api/onnx.dart';
import 'package:omni_accelerant/src/rust/api/webcam.dart';

final PluginFrame _frame = PluginFrame(
  width: 4,
  height: 2,
  rgba: Uint8List(4 * 2 * 4),
);

DetectionBox _box(double score, {int classId = 0}) => DetectionBox(
  x1: 0,
  y1: 0,
  x2: 1,
  y2: 1,
  score: score,
  classId: PlatformInt64Util.from(classId),
);

DetectionSettings _settings() => DetectionSettings(scoreThreshold: 0.25);

ImageDetectionRun _run(List<DetectionBox> boxes) => ImageDetectionRun(
  boxes: boxes,
  backend: 'ort',
  executionProvider: 'xnnpack',
  model: 'deim_dfine_n_coco.onnx',
);

void main() {
  test('it names the APK model once, then publishes confident boxes and the engine', () async {
    var named = 0;
    final AndroidFrameDetection detection = AndroidFrameDetection(
      settings: _settings(),
      nameModel: () async {
        named++;
        return '/files/models/deim_dfine_n_coco.onnx';
      },
      frame: () async => _frame,
      detect: (_, _) async => _run(<DetectionBox>[_box(0.9), _box(0.1)]),
      period: const Duration(hours: 1),
    );
    await detection.start();
    await detection.start();
    expect(named, 1);
    expect(detection.running, isTrue);

    await detection.tick();
    final FrameDetections live = detection.live.value;
    expect(live.engine, 'ort on xnnpack · deim_dfine_n_coco.onnx');
    expect(live.boxes.map((DetectionBox b) => b.score), <double>[0.9]);
    expect((live.width, live.height), (4, 2));

    detection.stop();
    expect(detection.running, isFalse);
    expect(detection.live.value.boxes, isEmpty);
    detection.dispose();
  });

  test('a recording gets each frame\'s copy and detection under the number the core gets', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    var nowUs = 0;
    final ProfilingRecorder recorder = ProfilingRecorder(now: () => nowUs);
    addTearDown(recorder.stop);
    final List<int> numbers = <int>[];
    final AndroidFrameDetection detection = AndroidFrameDetection(
      settings: _settings(),
      nameModel: () async => '/m.onnx',
      frame: () async {
        nowUs += 10000;
        return _frame;
      },
      detect: (_, int number) async {
        numbers.add(number);
        // The model loads inside the first call.
        nowUs += const <int, int>{0: 900000, 1: 90000}[number] ?? 40000;
        return _run(<DetectionBox>[_box(0.9), _box(0.1)]);
      },
      clock: () => Duration(microseconds: nowUs),
      recorder: recorder,
      period: const Duration(hours: 1),
    );
    addTearDown(detection.dispose);
    await detection.start();
    await detection.tick();
    recorder.start();
    await detection.tick();
    await detection.tick();

    expect(numbers, <int>[0, 1, 2]);
    expect(
      <(ProfileStep, int, int, num?)>[
        for (final ProfileSpan span in recorder.spans)
          (
            span.step,
            span.startUs - recorder.startedUs,
            span.durationUs,
            span.args['frame'],
          ),
      ],
      <(ProfileStep, int, int, num?)>[
        (ProfileStep.capture, 0, 10000, 1),
        (ProfileStep.detection, 10000, 90000, 1),
        (ProfileStep.capture, 100000, 10000, 2),
        (ProfileStep.detection, 110000, 40000, 2),
      ],
    );
    expect(
      recorder.spans.last.args['fps'],
      10,
      reason: 'by the beat on which the pictures are asked for',
    );
    expect(
      recorder.spans.last.args['detections'],
      1,
      reason: 'the app keeps one of the two boxes',
    );

    detection.stop();
    nowUs += 60000000;
    await detection.start();
    await detection.tick();
    await detection.tick();
    expect(recorder.spans.last.args['fps'], 20, reason: 'a pause is no frame');
  });

  test('the class filter and the threshold apply to the next frame', () async {
    final DetectionSettings settings = _settings();
    final AndroidFrameDetection detection = AndroidFrameDetection(
      settings: settings,
      nameModel: () async => '/m.onnx',
      frame: () async => _frame,
      detect: (_, _) async => _run(<DetectionBox>[
        _box(0.9),
        _box(0.8, classId: 15),
        _box(0.3, classId: 15),
      ]),
      period: const Duration(hours: 1),
    );
    addTearDown(detection.dispose);
    Future<List<(int, double)>> next() async {
      await detection.tick();
      return <(int, double)>[
        for (final DetectionBox box in detection.live.value.boxes)
          (box.classId.toInt(), box.score),
      ];
    }

    await detection.start();
    expect(await next(), <(int, double)>[(0, 0.9), (15, 0.8), (15, 0.3)]);
    settings.remember(classes: <int>[15]);
    expect(await next(), <(int, double)>[(15, 0.8), (15, 0.3)]);
    settings.remember(scoreThreshold: 0.4);
    expect(await next(), <(int, double)>[(15, 0.8)]);
  });

  test(
    'the live state carries the frame rate and the time per frame',
    () async {
      Duration now = Duration.zero;
      var detections = 0;
      final AndroidFrameDetection detection = AndroidFrameDetection(
        settings: _settings(),
        nameModel: () async => '/m.onnx',
        frame: () async => _frame,
        detect: (_, _) async {
          // The model loads inside the first call.
          now += Duration(milliseconds: detections++ == 0 ? 900 : 40);
          return _run(const <DetectionBox>[]);
        },
        clock: () => now,
        period: const Duration(hours: 1),
      );
      addTearDown(detection.dispose);
      Future<(double?, double?)> next() async {
        await detection.tick();
        final FrameDetections live = detection.live.value;
        // Up to the next beat of the app's half second.
        now += const Duration(milliseconds: 460);
        return (live.fps, live.ms);
      }

      await detection.start();
      expect(await next(), (null, null), reason: 'it waited for the model');
      expect(await next(), (null, 40), reason: 'one frame is no rate yet');
      expect(await next(), (2, 40));

      detection.stop();
      now += const Duration(minutes: 1);
      await detection.start();
      expect(await next(), (null, 40), reason: 'a pause is no slow frame');
      expect(await next(), (2, 40));
    },
  );

  test(
    'a start whose model call throws shows the error and does not tick',
    () async {
      final AndroidFrameDetection detection = AndroidFrameDetection(
        settings: _settings(),
        nameModel: () async => throw StateError('no controller'),
        frame: () async => _frame,
        detect: (_, _) async => _run(const <DetectionBox>[]),
      );
      await detection.start();
      expect(detection.running, isFalse);
      expect(detection.live.value.error, contains('no controller'));
      detection.dispose();
    },
  );

  test('an APK without a detector says so and does not tick', () async {
    var frames = 0;
    final AndroidFrameDetection detection = AndroidFrameDetection(
      settings: _settings(),
      nameModel: () async => null,
      frame: () async {
        frames++;
        return _frame;
      },
      detect: (_, _) async => _run(const <DetectionBox>[]),
    );
    await detection.start();
    expect(detection.running, isFalse);
    expect(detection.live.value.noDetector, isTrue);
    expect(frames, 0);
    detection.dispose();
  });

  test(
    'a tick while one runs is skipped; a failure is shown, not thrown',
    () async {
      final Completer<ImageDetectionRun> slow = Completer<ImageDetectionRun>();
      var detects = 0;
      final AndroidFrameDetection detection = AndroidFrameDetection(
        settings: _settings(),
        nameModel: () async => '/m.onnx',
        frame: () async => _frame,
        detect: (_, _) {
          detects++;
          return slow.future;
        },
        period: const Duration(hours: 1),
      );
      await detection.start();
      final Future<void> first = detection.tick();
      await detection.tick();
      slow.completeError(StateError('ORT refused the model'));
      await first;
      expect(detects, 1);
      expect(detection.live.value.error, contains('ORT refused the model'));
      detection.dispose();
    },
  );

  test(
    'no frame yet publishes nothing, and a stop during a run drops its boxes',
    () async {
      PluginFrame? next;
      final Completer<ImageDetectionRun> run = Completer<ImageDetectionRun>();
      final AndroidFrameDetection detection = AndroidFrameDetection(
        settings: _settings(),
        nameModel: () async => '/m.onnx',
        frame: () async => next,
        detect: (_, _) => run.future,
        period: const Duration(hours: 1),
      );
      await detection.start();
      await detection.tick();
      expect(detection.live.value.engine, isEmpty);

      next = _frame;
      final Future<void> pending = detection.tick();
      await Future<void>.delayed(Duration.zero);
      detection.stop();
      run.complete(_run(<DetectionBox>[_box(0.9)]));
      await pending;
      expect(detection.live.value.boxes, isEmpty);
      detection.dispose();
    },
  );

  test('the live boxes are the overlay in the frame size, labelled by the class list', () {
    final FrameDetections live = FrameDetections(
      boxes: <DetectionBox>[
        DetectionBox(
          x1: 1,
          y1: 2,
          x2: 3,
          y2: 4,
          score: 0.9,
          classId: PlatformInt64Util.from(0),
        ),
        DetectionBox(
          x1: 0,
          y1: 0,
          x2: 1,
          y2: 1,
          score: 0.8,
          classId: PlatformInt64Util.from(1),
        ),
        DetectionBox(
          x1: 0,
          y1: 0,
          x2: 1,
          y2: 1,
          score: 0.7,
          classId: PlatformInt64Util.from(7),
        ),
      ],
      width: 4,
      height: 2,
      engine: 'ort on xnnpack',
    );
    final OverlayFrame frame = overlayFrameOf(live, const <String>[
      'person',
      'bicycle',
    ]);
    expect(frame.source, const Size(4, 2));
    expect(frame.boxes.map((OverlayBox box) => box.label), <String>[
      'person',
      'bicycle',
      '7',
    ]);
    expect(frame.boxes.first.rect, const Rect.fromLTRB(1, 2, 3, 4));
    expect(frame.boxes.first.classId, 0);
  });
}
