import 'dart:async';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:omni_accelerant/src/camera_view/detection_stats.dart';
import 'package:omni_accelerant/src/camera_view/detection_overlay.dart';
import 'package:omni_accelerant/src/camera_view/detection_frame.dart';
import 'package:omni_accelerant/Pages/ImageDetectionPage/camera_detection_view.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/camera/local_camera_api.dart';
import 'package:omni_accelerant/src/inference/inference_backend.dart';

class _Frame extends CameraFrame {
  const _Frame() : super(640, 480);
}

/// A camera that opens, lists two devices and hands out frames, or refuses as told.
class _FakeCamera implements LocalCamera {
  _FakeCamera({this.refusal, this.unavailable});

  final CameraRefusal? refusal;
  @override
  final CameraRefusal? unavailable;
  final List<String?> opened = [];
  int closed = 0;
  bool _open = false;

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
    opened.add(deviceId);
    _open = true;
    return const CameraSize(640, 480);
  }

  @override
  Future<CameraFrame?> grab() async => _open ? const _Frame() : null;

  @override
  Future<void> close() async {
    _open = false;
    closed++;
  }
}

/// A backend that answers each frame once the test lets it.
class _FrameBackend implements InferenceBackend {
  final List<Completer<InferenceProbe>> frames = [];

  @override
  Future<InferenceProbe> detectFrame(
    CameraFrame frame, {
    double threshold = 0.4,
  }) {
    final answer = Completer<InferenceProbe>();
    frames.add(answer);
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
    double threshold = 0.4,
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

Widget _host(Widget child) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

void main() {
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
      await tester.pump();
      expect(
        backend.frames,
        hasLength(1),
        reason: 'no second frame before the first answer',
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
}
