@TestOn('vm')
library;

import 'dart:async';
import 'dart:convert';

import 'package:anthology_test_support/fake_file_actions.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kataglyphis_native_inference/kataglyphis_native_inference.dart';
import 'package:material_ui/material_ui.dart';
import 'package:anthology/Widgets/Detection/detection_frame.dart';
import 'package:omni_accelerant/Pages/ImageDetectionPage/image_drop_stub.dart';
import 'package:omni_accelerant/Pages/ImageDetectionPage/native_image_detection_page.dart';
import 'package:omni_accelerant/src/inference/inference_backend.dart';
import 'package:omni_accelerant/src/inference/native_image_detection.dart';
import 'package:omni_accelerant/src/rust/api/onnx.dart' show ImageDetectionRun;
import 'package:omni_accelerant/src/rust/api/webcam.dart';
import 'package:omni_accelerant/src/rust/frb_generated.dart';

import 'support/fake_detector_labels.dart';
import 'support/image_page_app.dart';

/// A 2x3 RGBA PNG: real bytes for the engine's decoder and Image.memory.
final Uint8List _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAIAAAADCAYAAAC56t6BAAAAEUlEQVR4nGMQUDD4D8IMGAwAZpMIO34WcbIAAAAASUVORK5CYII=',
);

DetectionBox _box(int classId, double score) => DetectionBox(
  x1: 0,
  y1: 0,
  x2: 1,
  y2: 2,
  score: score,
  classId: PlatformInt64Util.from(classId),
);

/// Two cats, a dog just under the start score and an id past the label list just over it, as the Rust core answers.
class _Detector extends FakeDetectorLabelsApi {
  final List<(int, int, List<int>)> frames = [];
  final List<String> devices = [];

  /// The models named and the detections, in the order the core got them.
  final List<String> order = [];

  static final List<DetectionBox> _boxes = <DetectionBox>[
    _box(15, 0.93),
    _box(15, 0.81),
    _box(16, 0.29),
    _box(99, 0.31),
  ];

  @override
  List<DetectionBox> crateApiOnnxDetectRgba({
    required List<int> rgba,
    required int width,
    required int height,
    required Int64List classes,
  }) {
    frames.add((width, height, <int>[for (final c in classes) c.toInt()]));
    return _boxes;
  }

  @override
  ImageDetectionRun crateApiOnnxDetectRgbaOn({
    required String device,
    required List<int> rgba,
    required int width,
    required int height,
    required Int64List classes,
  }) {
    devices.add(device);
    order.add('detect');
    frames.add((width, height, <int>[for (final c in classes) c.toInt()]));
    return ImageDetectionRun(
      boxes: _boxes,
      backend: 'ort',
      executionProvider: 'cpu',
      model: 'detector.onnx',
    );
  }

  @override
  void crateApiOnnxUseAppModel({required String path}) => order.add(path);
}

Future<void> _pumpNative(
  WidgetTester tester, {
  required FakeFileActions files,
  Future<ImageDetection> Function(Uint8List image)? detect,
  Locale locale = const Locale('en'),
}) => pumpImagePage(
  tester,
  (appAttributes, footer) => NativeImageDetectionPage(
    appAttributes: appAttributes,
    footer: footer,
    fileActions: files,
    detect: detect,
  ),
  locale: locale,
);

Future<void> _choose(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('detection-pick')));
  await tester.pump();
  await tester.pump();
}

FakeFileActions _picking(Uint8List bytes) =>
    FakeFileActions(picked: (name: 'two_cats.jpg', bytes: bytes));

void main() {
  final _Detector detector = _Detector();
  // flutter_test's own default is Android, where a detection first asks the plugin for the APK's model.
  final TargetPlatformVariant desktop = TargetPlatformVariant.only(
    TargetPlatform.linux,
  );
  final TargetPlatformVariant android = TargetPlatformVariant.only(
    TargetPlatform.android,
  );
  setUpAll(() => RustLib.initMock(api: detector));

  testWidgets('the bridge sees the decoded frame and every class', (
    tester,
  ) async {
    final ImageDetection? found = await tester.runAsync(
      () => detectImageNatively(_png),
    );
    final (int width, int height, List<int> classes) = detector.frames.last;
    expect((width, height, classes.isEmpty), (2, 3, true));
    expect((found!.width, found.height), (2, 3));
    expect(
      [for (final d in found.detections) (d.label, d.classId, d.score)],
      [('cat', 15, 0.93), ('cat', 15, 0.81), ('99', 99, 0.31)],
    );
    expect(found.ms.keys, ['decode', 'run']);
    expect(detector.devices.last, 'auto');
    expect(found.engine, 'ort on cpu · detector.onnx');
    expect(found.model, 'detector.onnx');
  }, variant: desktop);

  testWidgets('the page names the engine that ran the picture', (tester) async {
    await _pumpNative(
      tester,
      files: _picking(_png),
      detect: (_) async => const ImageDetection(
        width: 2,
        height: 3,
        detections: <Detection>[],
        ms: <String, double>{},
        engine: 'ort on cpu · deim_dfine_n_coco.onnx',
        model: 'deim_dfine_n_coco.onnx',
      ),
    );
    expect(find.textContaining('DEIM'), findsNothing);

    await _choose(tester);
    expect(find.text('DEIM-D-FINE-N on this device'), findsOneWidget);
    expect(find.textContaining('ort on cpu'), findsNothing);
    expect(
      find.byTooltip('ort on cpu · deim_dfine_n_coco.onnx'),
      findsOneWidget,
    );
  });

  testWidgets('a detector without a name leaves "this device"', (tester) async {
    await _pumpNative(
      tester,
      files: _picking(_png),
      detect: (_) async => const ImageDetection(
        width: 2,
        height: 3,
        detections: <Detection>[],
        ms: <String, double>{},
        engine: 'ort on cpu',
      ),
    );
    await _choose(tester);
    expect(find.text('This device'), findsOneWidget);
    expect(find.byTooltip('ort on cpu'), findsOneWidget);
  });

  test('a detector the app does not know keeps its file name', () {
    expect(detectorLabel('yolo26n.onnx'), 'yolo26n');
  });

  testWidgets('a chosen picture shows its two cats and their boxes', (
    tester,
  ) async {
    final ImageDetection? found = await tester.runAsync(
      () => detectImageNatively(_png),
    );
    final List<Uint8List> detected = [];
    final files = _picking(_png);
    await _pumpNative(
      tester,
      files: files,
      detect: (image) async {
        detected.add(image);
        return found!;
      },
    );
    expect(find.text('Pick an image'), findsOneWidget);

    await _choose(tester);
    final pick = files.picks.single;
    expect(pick.label, 'Images');
    expect(pick.extensions, containsAll(['jpg', 'png']));
    expect(pick.mimeTypes, containsAll(['image/jpeg', 'image/png']));
    expect(detected.single, _png);
    expect(find.byKey(const Key('detection-boxes')), findsOneWidget);
    expect(find.byType(DetectionFrame), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('detection-summary'))).data,
      startsWith('3 found in '),
    );
    expect(find.text('cat 93 %'), findsOneWidget);
    expect(find.text('cat 81 %'), findsOneWidget);
    expect(find.textContaining('dog'), findsNothing);
  }, variant: desktop);

  testWidgets('German names the cats Katze', (tester) async {
    final ImageDetection? found = await tester.runAsync(
      () => detectImageNatively(_png),
    );
    await _pumpNative(
      tester,
      files: _picking(_png),
      detect: (_) async => found!,
      locale: const Locale('de'),
    );
    await _choose(tester);
    expect(find.text('Katze 93 %'), findsOneWidget);
  }, variant: desktop);

  /// Answers the plugin's `detectorModel` with [path] for the rest of the test.
  void apkShips(WidgetTester tester, String? path) {
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      NativeInferenceChannel.channel,
      (MethodCall call) async => call.method == 'detectorModel' ? path : null,
    );
    addTearDown(
      () => messenger.setMockMethodCallHandler(
        NativeInferenceChannel.channel,
        null,
      ),
    );
  }

  testWidgets(
    'on Android the APK\'s model is named before the first detection, and its devices are offered',
    (tester) async {
      apkShips(tester, '/files/models/detector.onnx');
      detector.order.clear();
      await _pumpNative(tester, files: _picking(_png));
      expect(find.byKey(const Key('inference-details')), findsOneWidget);
      await tester.runAsync(() async {
        await tester.tap(find.byKey(const Key('detection-pick')));
        while (!detector.order.contains('detect')) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
      });
      await tester.pump();
      expect(detector.order, <String>['/files/models/detector.onnx', 'detect']);
      expect(detector.devices.last, 'auto');
      expect(find.text('cat 93 %'), findsOneWidget);
    },
    variant: android,
  );

  testWidgets('an APK without a detector says so and detects nothing', (
    tester,
  ) async {
    apkShips(tester, null);
    detector.order.clear();
    await _pumpNative(tester, files: _picking(_png));
    await tester.runAsync(() async {
      await tester.tap(find.byKey(const Key('detection-pick')));
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pump();
    expect(
      find.text('This APK ships no detector, so nothing is detected'),
      findsOneWidget,
    );
    expect(detector.order, isEmpty);
  }, variant: android);

  testWidgets('the desktop offers its devices', (tester) async {
    await _pumpNative(tester, files: _picking(_png));
    expect(find.byKey(const Key('inference-details')), findsOneWidget);
  }, variant: desktop);

  testWidgets('an empty result says nothing reached the threshold', (
    tester,
  ) async {
    await _pumpNative(
      tester,
      files: _picking(_png),
      detect: (_) async =>
          const ImageDetection(width: 2, height: 3, detections: [], ms: {}),
    );
    await _choose(tester);
    expect(
      find.text('Nothing found at $fakeStartScore or more.'),
      findsOneWidget,
    );
  });

  testWidgets(
    'a cancelled dialog changes nothing, a failed detection says why',
    (tester) async {
      var fail = false;
      final files = FakeFileActions();
      await _pumpNative(
        tester,
        files: files,
        detect: (_) async {
          if (fail) throw StateError('no model');
          return const ImageDetection(
            width: 2,
            height: 3,
            detections: [],
            ms: {},
          );
        },
      );
      await _choose(tester);
      expect(files.picks, hasLength(1));
      expect(find.byKey(const Key('detection-error')), findsNothing);
      expect(find.byKey(const Key('detection-summary')), findsNothing);

      files.picked = (name: 'ok.png', bytes: _png);
      await _choose(tester);
      expect(find.byKey(const Key('detection-error')), findsNothing);
      fail = true;
      await _choose(tester);
      expect(
        find.text('Detection failed: Bad state: no model'),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('detection-summary')),
        findsOneWidget,
        reason: 'a failed detection keeps the last picture',
      );
    },
  );

  test('natively nothing listens for dropped images', () {
    listenForDroppedImages((_) {})();
  });

  testWidgets(
    'the bundled example needs no dialog, and covers the last boxes',
    (tester) async {
      final files = _picking(_png);
      final ImageDetection found = (await tester.runAsync(
        () => detectImageNatively(_png),
      ))!;
      final answers = <Completer<ImageDetection>>[];
      final detected = <Uint8List>[];
      await _pumpNative(
        tester,
        files: files,
        detect: (image) {
          detected.add(image);
          return (answers..add(Completer<ImageDetection>())).last.future;
        },
      );
      await _choose(tester);
      answers.last.complete(found);
      await tester.pump();
      await tester.pump();
      expect(find.byKey(const Key('detection-boxes')), findsOneWidget);

      await tester.runAsync(() async {
        await tester.tap(find.byKey(const Key('detection-example')));
        while (detected.length < 2) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
      });
      await tester.pump();
      expect(files.picks, hasLength(1));
      expect(detected.last.take(2), <int>[0xFF, 0xD8], reason: 'a JPEG');
      expect(find.byKey(const Key('detection-boxes')), findsNothing);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      await tester.runAsync(() async => answers.last.complete(found));
      await tester.pump();
      expect(find.byKey(const Key('detection-boxes')), findsOneWidget);
    },
    variant: desktop,
  );

  testWidgets('one button leads to the live camera', (tester) async {
    await expectCameraOpens(
      tester,
      (appAttributes, footer) => NativeImageDetectionPage(
        appAttributes: appAttributes,
        footer: footer,
        fileActions: FakeFileActions(),
      ),
    );
  });
}
