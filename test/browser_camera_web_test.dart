@TestOn('browser')
library;

import 'package:anthology/material_compatibility.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:omni_accelerant/Pages/StreamPage/browser_camera_section.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/camera/local_camera.dart';
import 'package:anthology/Widgets/Detection/detection_overlay.dart';
import 'package:omni_accelerant/src/camera_view/detection_settings.dart';
import 'package:omni_accelerant/src/inference/inference_backend.dart';

// check-web-camera.sh sets it and starts Chrome with a fake camera; without it no camera may open.
const bool _fakeCamera = bool.fromEnvironment('OMNI_FAKE_CAMERA');

/// The worker's part, answered at once: a cat over a person on every frame of the real camera.
class _Worker implements InferenceBackend {
  final List<double> thresholds = <double>[];

  @override
  Future<InferenceProbe> classNames() async =>
      const InferenceProbe(classNames: <String>['person', 'bicycle', 'cat']);

  @override
  Future<InferenceProbe> detectFrame(
    CameraFrame frame, {
    required double threshold,
  }) async {
    thresholds.add(threshold);
    return InferenceProbe(
      detection: ImageDetection(
        width: frame.width,
        height: frame.height,
        ms: const <String, double>{'run': 5},
        detections: const <Detection>[
          Detection(
            x1: 1,
            y1: 1,
            x2: 40,
            y2: 40,
            score: 0.9,
            classId: 2,
            label: 'cat',
          ),
          Detection(
            x1: 50,
            y1: 1,
            x2: 90,
            y2: 80,
            score: 0.6,
            classId: 0,
            label: 'person',
          ),
        ],
      ),
    );
  }

  @override
  Future<InferenceProbe> plan() async => const InferenceProbe();

  @override
  Future<InferenceProbe> load() async => const InferenceProbe();

  @override
  Future<InferenceProbe> detect(
    Uint8List image, {
    required double threshold,
  }) async => const InferenceProbe();

  @override
  void dispose() {}
}

List<String> _drawn(WidgetTester tester) => tester
    .widget<DetectionOverlay>(find.byType(DetectionOverlay))
    .frame
    .boxes
    .map((OverlayBox box) => box.label)
    .toList();

// Real frames arrive outside the test's fake clock; a few real milliseconds let the next one through, and a busy machine takes longer for [first].
Future<void> _frames(WidgetTester tester, {Finder? first}) async {
  for (
    int i = 0;
    i < 20 || (i < 400 && (first?.evaluate().isEmpty ?? false));
    i++
  ) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
  }
}

void main() {
  testWidgets(
    'the browser camera on the Stream page filters by class and threshold',
    (WidgetTester tester) async {
      final _Worker worker = _Worker();
      final DetectionSettings settings = DetectionSettings(
        scoreThreshold: 0.25,
      );
      await tester.pumpWidget(
        MaterialApp(
          builder: anthologyMaterialBuilder,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...anthologyLocalizationsDelegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: Scaffold(
            body: SingleChildScrollView(
              child: BrowserCameraSection(
                backend: worker,
                camera: createLocalCamera(),
                settings: settings,
                video: const SizedBox(),
              ),
            ),
          ),
        ),
      );
      await _frames(tester);
      await tester.tap(find.byKey(const Key('camera-start')));
      await _frames(tester, first: find.byType(DetectionOverlay));
      expect(_drawn(tester), <String>['cat', 'person']);

      await tester.tap(find.byKey(const ValueKey<String>('classPicker')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('person').last);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      await _frames(tester);
      expect(_drawn(tester), <String>['person']);

      settings.setThreshold(0.7);
      await _frames(tester);
      expect(worker.thresholds.last, 0.7);
      expect(_drawn(tester), isEmpty);

      await tester.tap(find.byKey(const Key('camera-stop')));
      await _frames(tester);
    },
    skip: !_fakeCamera,
  );
}
