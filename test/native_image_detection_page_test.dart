@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/ImageDetectionPage/image_detection_page.dart';
import 'package:omni_accelerant/Pages/ImageDetectionPage/image_file_picker_stub.dart';
import 'package:omni_accelerant/Pages/ImageDetectionPage/native_image_detection_page.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/inference/inference_backend.dart';
import 'package:omni_accelerant/src/inference/native_image_detection.dart';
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

/// Two cats, a dog under the threshold and an id past the label list, as the Rust core answers for every class.
class _Detector extends FakeDetectorLabelsApi {
  final List<(int, int, List<int>)> frames = [];

  @override
  List<DetectionBox> crateApiOnnxDetectRgba({
    required List<int> rgba,
    required int width,
    required int height,
    required Int64List classes,
  }) {
    frames.add((width, height, <int>[for (final c in classes) c.toInt()]));
    return <DetectionBox>[
      _box(15, 0.93),
      _box(15, 0.81),
      _box(16, 0.39),
      _box(99, 0.5),
    ];
  }
}

Future<void> _pumpNative(
  WidgetTester tester, {
  required Future<Uint8List?> Function(String path) read,
  required Future<ImageDetection> Function(Uint8List image) detect,
  Locale locale = const Locale('en'),
}) => pumpImagePage(
  tester,
  (appAttributes, footer) => NativeImageDetectionPage(
    appAttributes: appAttributes,
    footer: footer,
    readImage: read,
    detect: detect,
  ),
  locale: locale,
);

Future<void> _choose(WidgetTester tester, String path) async {
  await tester.enterText(find.byKey(const Key('detection-path')), path);
  await tester.tap(find.byKey(const Key('detection-pick')));
  await tester.pump();
  await tester.pump();
}

void main() {
  final _Detector detector = _Detector();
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
      [('cat', 15, 0.93), ('cat', 15, 0.81), ('99', 99, 0.5)],
    );
    expect(found.ms.keys, ['decode', 'run']);
  });

  testWidgets('a chosen picture shows its two cats and their boxes', (
    tester,
  ) async {
    final ImageDetection? found = await tester.runAsync(
      () => detectImageNatively(_png),
    );
    final List<String> read = [];
    final List<Uint8List> detected = [];
    await _pumpNative(
      tester,
      read: (path) async {
        read.add(path);
        return _png;
      },
      detect: (image) async {
        detected.add(image);
        return found!;
      },
    );
    expect(find.text('Image file'), findsOneWidget);

    await _choose(tester, ' /photos/two_cats.jpg ');
    expect(read, ['/photos/two_cats.jpg']);
    expect(detected.single, _png);
    expect(find.byKey(const Key('detection-boxes')), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('detection-summary'))).data,
      startsWith('3 found in '),
    );
    expect(find.text('cat · 93 %'), findsOneWidget);
    expect(find.text('cat · 81 %'), findsOneWidget);
    expect(find.textContaining('dog'), findsNothing);
  });

  testWidgets('German names the cats Katze', (tester) async {
    final ImageDetection? found = await tester.runAsync(
      () => detectImageNatively(_png),
    );
    await _pumpNative(
      tester,
      read: (_) async => _png,
      detect: (_) async => found!,
      locale: const Locale('de'),
    );
    await _choose(tester, 'two_cats.jpg');
    expect(find.text('Katze · 93 %'), findsOneWidget);
  });

  testWidgets('an empty result says nothing reached the threshold', (
    tester,
  ) async {
    await _pumpNative(
      tester,
      read: (_) async => _png,
      detect: (_) async =>
          const ImageDetection(width: 2, height: 3, detections: [], ms: {}),
    );
    await _choose(tester, 'empty.png');
    expect(find.text('Nothing found at 0.4 or more.'), findsOneWidget);
  });

  testWidgets('an unreadable path and a failed detection say why', (
    tester,
  ) async {
    var fail = false;
    await _pumpNative(
      tester,
      read: (path) async => path == 'missing.jpg' ? null : _png,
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
    await tester.tap(find.byKey(const Key('detection-pick')));
    await tester.pump();
    expect(find.byKey(const Key('detection-error')), findsNothing);

    await _choose(tester, 'missing.jpg');
    expect(find.text('Cannot read missing.jpg'), findsOneWidget);

    await _choose(tester, 'ok.png');
    expect(find.byKey(const Key('detection-error')), findsNothing);
    fail = true;
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    await tester.pump();
    expect(find.text('Detection failed: Bad state: no model'), findsOneWidget);
    expect(
      find.byKey(const Key('detection-summary')),
      findsOneWidget,
      reason: 'a failed detection keeps the last picture',
    );
  });

  test('a typed path is read from the disk, a missing one is null', () async {
    final dir = await Directory.systemTemp.createTemp('omni-image');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/a.png')..writeAsBytesSync(_png);
    expect(await readImagePath(file.path), _png);
    expect(await readImagePath('${dir.path}/missing.png'), isNull);
    expect(await pickImageFile(), isNull);
    listenForDroppedImages((_) {})();
  });

  group('the link to the page', () {
    Future<void> pumpLink(WidgetTester tester) => tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: Locale('en'),
        home: Scaffold(body: ImageDetectionLink()),
      ),
    );

    testWidgets('shows on the desktop, which runs the page', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      await pumpLink(tester);
      expect(
        find.text('Detect objects in an image, on this computer'),
        findsOneWidget,
      );
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      expect(imageDetectionAvailable(), isTrue);
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('is absent on Android, which has no model', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      await pumpLink(tester);
      expect(find.byKey(const Key('image-detection-link')), findsNothing);
      debugDefaultTargetPlatformOverride = null;
    });
  });
}
