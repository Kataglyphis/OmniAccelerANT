import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:omni_accelerant/src/camera_view/detection_stats.dart';
import 'package:omni_accelerant/src/camera_view/detection_overlay.dart';
import 'package:omni_accelerant/src/camera_view/detection_settings.dart';
import 'package:omni_accelerant/src/camera_view/detection_frame.dart';
import 'package:omni_accelerant/Pages/ImageDetectionPage/camera_detection_view.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/camera/local_camera_api.dart';
import 'package:omni_accelerant/src/inference/inference_backend.dart';
import 'package:omni_accelerant/src/profiling/profiling_recorder.dart';
import 'package:omni_accelerant/src/profiling/profiling_stats.dart';
import 'package:omni_accelerant/src/rust/frb_generated.dart';

import 'support/fake_detector_labels.dart';

class _Frame extends CameraFrame {
  const _Frame() : super(640, 480);
}

/// A camera that opens, lists two devices and hands out frames, or refuses as told.
class _FakeCamera implements LocalCamera {
  _FakeCamera({this.refusal, this.unavailable, this.onGrab});

  final CameraRefusal? refusal;
  @override
  final CameraRefusal? unavailable;
  final void Function()? onGrab;
  final List<String?> opened = [];
  int closed = 0;
  bool _open = false;

  /// Holds the next open back until the test completes it, as a permission prompt does.
  Completer<void>? gate;
  Object? openError;
  Object? grabError;
  bool get isOpen => _open;

  @override
  String get viewType => 'fake-camera';

  @override
  Future<List<CameraDevice>> list() async => const [
    CameraDevice(id: 'a', label: 'Front', index: 0),
    CameraDevice(id: 'b', label: '', index: 1),
  ];

  @override
  Future<CameraSize> open(String? deviceId) async {
    final refused = refusal;
    if (refused != null) throw CameraRefused(refused, 'by the test');
    final failure = openError;
    if (failure != null) throw failure;
    opened.add(deviceId);
    await gate?.future;
    _open = true;
    return const CameraSize(640, 480);
  }

  @override
  Future<CameraFrame?> grab() async {
    onGrab?.call();
    final failure = grabError;
    if (failure != null) throw failure;
    return _open ? const _Frame() : null;
  }

  @override
  Future<void> close() async {
    _open = false;
    closed++;
  }
}

/// A backend that answers each frame once the test lets it.
class _FrameBackend implements InferenceBackend {
  final List<Completer<InferenceProbe>> frames = [];
  final List<double> thresholds = [];

  @override
  Future<InferenceProbe> classNames() async =>
      const InferenceProbe(classNames: ['person', 'bicycle', 'cat']);

  @override
  Future<InferenceProbe> detectFrame(
    CameraFrame frame, {
    required double threshold,
  }) {
    final answer = Completer<InferenceProbe>();
    frames.add(answer);
    thresholds.add(threshold);
    return answer.future;
  }

  @override
  Future<InferenceProbe> plan() async =>
      const InferenceProbe.refused('unused', '');

  @override
  Future<InferenceProbe> load() async =>
      const InferenceProbe.refused('unused', '');

  @override
  Future<InferenceProbe> detect(
    Uint8List image, {
    required double threshold,
  }) async => const InferenceProbe.refused('unused', '');

  @override
  void dispose() {}
}

InferenceProbe _cat(double ms) => InferenceProbe(
  detection: ImageDetection(
    width: 640,
    height: 480,
    ms: {'run': ms},
    detections: const [
      Detection(
        x1: 10,
        y1: 10,
        x2: 100,
        y2: 100,
        score: 0.9,
        classId: 15,
        label: 'cat',
      ),
    ],
  ),
);

/// A cat and a person, the person under the cat's score.
InferenceProbe _catAndPerson() => const InferenceProbe(
  detection: ImageDetection(
    width: 640,
    height: 480,
    ms: {'run': 8},
    detections: [
      Detection(
        x1: 10,
        y1: 10,
        x2: 100,
        y2: 100,
        score: 0.9,
        classId: 2,
        label: 'cat',
      ),
      Detection(
        x1: 200,
        y1: 10,
        x2: 300,
        y2: 200,
        score: 0.6,
        classId: 0,
        label: 'person',
      ),
    ],
  ),
);

List<String> _drawn(WidgetTester tester) => tester
    .widget<DetectionOverlay>(find.byType(DetectionOverlay))
    .frame
    .boxes
    .map((box) => box.label)
    .toList();

Widget _host(Widget child) => MaterialApp(
  locale: const Locale('en'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

void main() {
  setUpAll(() => RustLib.initMock(api: FakeDetectorLabelsApi()));

  testWidgets(
    'a recording splits a frame into the grab, the worker\'s steps and the way back',
    (tester) async {
      var nowUs = 1000000;
      final recorder = ProfilingRecorder(now: () => nowUs);
      addTearDown(recorder.stop);
      final backend = _FrameBackend();
      await tester.pumpWidget(
        _host(
          CameraDetectionView(
            backend: backend,
            camera: _FakeCamera(onGrab: () => nowUs += 1000),
            video: const SizedBox(),
            recorder: recorder,
            settings: DetectionSettings(
              scoreThreshold: 0.25,
              classes: const [15],
            ),
          ),
        ),
      );
      recorder.start();
      await tester.tap(find.byKey(const Key('camera-start')));
      await tester.pump();
      await tester.pump();
      // The worker began 2 ms after the grab, needed 24 ms, and its answer took 3 ms.
      nowUs += 29000;
      backend.frames.single.complete(
        const InferenceProbe(
          detection: ImageDetection(
            width: 640,
            height: 480,
            ms: {'decode': 4, 'preprocess': 3, 'run': 15, 'postprocess': 2},
            endedMs: 1027,
            detections: [
              Detection(
                x1: 10,
                y1: 10,
                x2: 100,
                y2: 100,
                score: 0.9,
                classId: 15,
                label: 'cat',
              ),
              Detection(
                x1: 200,
                y1: 10,
                x2: 300,
                y2: 200,
                score: 0.8,
                classId: 0,
                label: 'person',
              ),
            ],
          ),
        ),
      );
      await tester.pump();

      final pipeline = CameraPipeline.of(recorder.spans)!;
      expect(
        pipeline.parts.map((part, stats) => MapEntry(part, stats.medianUs)),
        <CameraPart, int>{
          CameraPart.capture: 1000,
          CameraPart.waiting: 2000,
          CameraPart.readBack: 4000,
          CameraPart.preprocess: 3000,
          CameraPart.model: 15000,
          CameraPart.postprocess: 2000,
          CameraPart.delivery: 3000,
        },
      );
      expect(recorder.spans.last.step, ProfileStep.detection);
      expect(recorder.spans.last.durationUs, 24000);
      expect(
        recorder.spans.last.args['detections'],
        1,
        reason: 'the page draws only the chosen class',
      );
    },
  );

  testWidgets(
    'frames go to the backend one at a time; boxes, rate and the camera list show',
    (tester) async {
      final camera = _FakeCamera();
      final backend = _FrameBackend();
      await tester.pumpWidget(
        _host(
          CameraDetectionView(
            backend: backend,
            camera: camera,
            video: const SizedBox(),
          ),
        ),
      );
      await tester.tap(find.byKey(const Key('camera-start')));
      await tester.pump();
      await tester.pump();
      expect(camera.opened, [null]);
      expect(backend.frames, hasLength(1));
      expect(backend.thresholds.single, fakeStartScore);
      await tester.pump();
      expect(
        backend.frames,
        hasLength(1),
        reason: 'no second frame before the first answer',
      );
      expect(find.textContaining('Loading the model'), findsOneWidget);
      expect(
        find.byType(DetectionStats),
        findsNothing,
        reason: 'zero found would be a false answer while the model loads',
      );
      backend.frames.single.complete(_cat(12));
      await tester.pump();
      await tester.pump();
      expect(find.byKey(const Key('detection-boxes')), findsOneWidget);
      expect(find.textContaining('12 ms'), findsOneWidget);
      // TP-W9.2: the browser's camera draws through the same frame, overlay and stats as the native one.
      expect(find.byType(DetectionFrame), findsOneWidget);
      expect(find.byType(DetectionOverlay), findsOneWidget);
      expect(find.byType(DetectionStats), findsOneWidget);
      expect(find.textContaining('Loading the model'), findsNothing);
      expect(find.byKey(const Key('camera-device')), findsOneWidget);
      expect(
        backend.frames,
        hasLength(2),
        reason: 'the answer asks for the next frame',
      );
      await tester.tap(find.byKey(const Key('camera-stop')));
      backend.frames.last.complete(_cat(5));
      await tester.pump();
      await tester.pump();
      expect(camera.closed, 1);
      expect(find.byKey(const Key('camera-start')), findsOneWidget);
    },
  );

  testWidgets(
    'the class filter and the threshold apply to the next frame (TP-W5.2)',
    (tester) async {
      final backend = _FrameBackend();
      final settings = DetectionSettings(scoreThreshold: 0.25);
      await tester.pumpWidget(
        _host(
          CameraDetectionView(
            backend: backend,
            camera: _FakeCamera(),
            settings: settings,
            video: const SizedBox(),
          ),
        ),
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('camera-start')));
      await tester.pump();
      await tester.pump();
      backend.frames.single.complete(_catAndPerson());
      await tester.pump();
      await tester.pump();
      expect(_drawn(tester), ['cat', 'person']);
      expect(find.textContaining('2 found'), findsOneWidget);

      // The filter offers the worker's names; picking person drops the cat at once.
      await tester.tap(find.byKey(const ValueKey<String>('classPicker')));
      await tester.pumpAndSettle();
      expect(find.text('bicycle'), findsOneWidget);
      await tester.tap(find.text('person').last);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(settings.classes, [0]);
      expect(_drawn(tester), ['person']);
      expect(find.textContaining('1 found'), findsOneWidget);

      // A higher threshold reaches the worker with the next frame and drops the person under it here.
      settings.setThreshold(0.7);
      await tester.pump();
      expect(_drawn(tester), isEmpty);
      backend.frames.last.complete(_catAndPerson());
      await tester.pump();
      await tester.pump();
      expect(backend.thresholds.last, 0.7);
      await tester.tap(find.byKey(const Key('camera-stop')));
      await tester.pump();
    },
  );

  testWidgets(
    'the words stand beside a wide picture and below one on a phone',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      for (final (Size window, bool beside) in [
        (const Size(1000, 800), true),
        (const Size(360, 800), false),
      ]) {
        tester.view.physicalSize = window;
        await tester.pumpWidget(_host(const SizedBox()));
        await tester.pumpWidget(
          _host(
            CameraDetectionView(
              backend: _FrameBackend(),
              camera: _FakeCamera(),
              video: const SizedBox(),
            ),
          ),
        );
        await tester.tap(find.byKey(const Key('camera-start')));
        await tester.pump();
        await tester.pump();
        final Rect picture = tester.getRect(find.byType(DetectionFrame));
        final Rect stop = tester.getRect(find.byKey(const Key('camera-stop')));
        expect(picture.width / picture.height, closeTo(4 / 3, 0.01));
        expect(stop.left > picture.right, beside);
        expect(stop.top > picture.bottom, !beside);
        await tester.tap(find.byKey(const Key('camera-stop')));
        await tester.pump();
      }
    },
  );

  testWidgets('a refused camera says why, in its own words', (tester) async {
    await tester.pumpWidget(
      _host(
        CameraDetectionView(
          backend: _FrameBackend(),
          camera: _FakeCamera(refusal: CameraRefusal.denied),
          video: const SizedBox(),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('camera-start')));
    await tester.pump();
    expect(find.textContaining('refused'), findsOneWidget);
    expect(find.byKey(const Key('camera-rate')), findsNothing);
  });

  testWidgets('a page without a camera refuses before asking the browser', (
    tester,
  ) async {
    final camera = _FakeCamera(unavailable: CameraRefusal.insecureContext);
    await tester.pumpWidget(
      _host(
        CameraDetectionView(
          backend: _FrameBackend(),
          camera: camera,
          video: const SizedBox(),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('camera-start')));
    await tester.pump();
    expect(find.textContaining('secure page'), findsOneWidget);
    expect(camera.opened, isEmpty);
  });

  testWidgets('a refused frame stops the loop and names the code', (
    tester,
  ) async {
    final backend = _FrameBackend();
    await tester.pumpWidget(
      _host(
        CameraDetectionView(
          backend: backend,
          camera: _FakeCamera(),
          video: const SizedBox(),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('camera-start')));
    await tester.pump();
    await tester.pump();
    backend.frames.single.complete(
      const InferenceProbe.refused('timeout', 'slow'),
    );
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('timeout: slow'), findsOneWidget);
    expect(backend.frames, hasLength(1), reason: 'a refusal ends the loop');
  });

  testWidgets('a second Start while the camera opens is ignored', (
    tester,
  ) async {
    final camera = _FakeCamera()..gate = Completer<void>();
    final backend = _FrameBackend();
    await tester.pumpWidget(
      _host(
        CameraDetectionView(
          backend: backend,
          camera: camera,
          video: const SizedBox(),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('camera-start')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('camera-start')));
    await tester.pump();
    expect(camera.opened, [null]);
    camera.gate!.complete();
    await tester.pump();
    await tester.pump();
    expect(backend.frames, hasLength(1), reason: 'one loop');
    await tester.tap(find.byKey(const Key('camera-stop')));
    await tester.pump();
  });

  testWidgets('leaving the page while the camera opens turns it off', (
    tester,
  ) async {
    final camera = _FakeCamera()..gate = Completer<void>();
    await tester.pumpWidget(
      _host(
        CameraDetectionView(
          backend: _FrameBackend(),
          camera: camera,
          video: const SizedBox(),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('camera-start')));
    await tester.pump();
    await tester.pumpWidget(_host(const SizedBox()));
    camera.gate!.complete();
    await tester.pump();
    expect(camera.isOpen, isFalse);
  });

  testWidgets('a page the shell hides turns the camera off', (tester) async {
    final camera = _FakeCamera();
    final backend = _FrameBackend();
    final shown = ValueNotifier<bool>(true);
    addTearDown(shown.dispose);
    await tester.pumpWidget(
      _host(
        ValueListenableBuilder<bool>(
          valueListenable: shown,
          builder: (context, enabled, child) =>
              TickerMode(enabled: enabled, child: child!),
          child: CameraDetectionView(
            backend: backend,
            camera: camera,
            video: const SizedBox(),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('camera-start')));
    await tester.pump();
    await tester.pump();
    shown.value = false;
    await tester.pump();
    await tester.pump();
    expect(camera.isOpen, isFalse);
    expect(find.byKey(const Key('camera-start')), findsOneWidget);
    backend.frames.single.complete(_cat(5));
    await tester.pump();
    expect(backend.frames, hasLength(1), reason: 'the loop ended');
  });

  testWidgets('switching the camera leaves one frame loop', (tester) async {
    final camera = _FakeCamera();
    final backend = _FrameBackend();
    await tester.pumpWidget(
      _host(
        CameraDetectionView(
          backend: backend,
          camera: camera,
          video: const SizedBox(),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('camera-start')));
    await tester.pump();
    await tester.pump();
    await tester.tap(find.byKey(const Key('camera-device')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Camera 2').last);
    await tester.pumpAndSettle();
    expect(camera.opened, [null, 'b']);
    expect(backend.frames, hasLength(2));
    backend.frames.first.complete(_cat(5));
    await tester.pump();
    await tester.pump();
    expect(backend.frames, hasLength(2), reason: 'the first loop ended');
    await tester.tap(find.byKey(const Key('camera-stop')));
    await tester.pump();
  });

  testWidgets('a camera that fails to open says why and stays off', (
    tester,
  ) async {
    final camera = _FakeCamera()..openError = StateError('the video stalled');
    await tester.pumpWidget(
      _host(
        CameraDetectionView(
          backend: _FrameBackend(),
          camera: camera,
          video: const SizedBox(),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('camera-start')));
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('the video stalled'), findsOneWidget);
    expect(find.byKey(const Key('camera-start')), findsOneWidget);
    expect(camera.closed, 1);
  });

  testWidgets('a frame that cannot be read ends the loop and says why', (
    tester,
  ) async {
    final camera = _FakeCamera()..grabError = StateError('no picture');
    await tester.pumpWidget(
      _host(
        CameraDetectionView(
          backend: _FrameBackend(),
          camera: camera,
          video: const SizedBox(),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('camera-start')));
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('no picture'), findsOneWidget);
  });
}
