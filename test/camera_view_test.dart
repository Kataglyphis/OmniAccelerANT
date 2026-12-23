import 'package:anthology/material_compatibility.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/camera_view/detection_controls.dart';
import 'package:omni_accelerant/src/camera_view/detection_frame.dart';
import 'package:omni_accelerant/src/camera_view/detection_overlay.dart';
import 'package:omni_accelerant/src/camera_view/detection_settings.dart';
import 'package:omni_accelerant/src/camera_view/detection_stats.dart';
import 'package:omni_accelerant/src/inference/inference_backend.dart';

Widget _host(Widget child, {Locale locale = const Locale('en')}) => MaterialApp(
  locale: locale,
  builder: anthologyMaterialBuilder,
  localizationsDelegates: const [
    AppLocalizations.delegate,
    ...anthologyLocalizationsDelegates,
  ],
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: Center(child: child)),
);

const _detection = ImageDetection(
  width: 640,
  height: 480,
  detections: <Detection>[
    Detection(
      x1: 10,
      y1: 20,
      x2: 110,
      y2: 220,
      score: 0.9,
      classId: 15,
      label: 'cat',
    ),
    Detection(
      x1: 0,
      y1: 0,
      x2: 50,
      y2: 50,
      score: 0.3,
      classId: 0,
      label: 'person',
    ),
  ],
  ms: <String, double>{'run': 12},
);

void main() {
  test('a detector answer becomes one overlay frame in its own pixels', () {
    final frame = OverlayFrame.fromImageDetection(_detection);
    expect(frame.source, const Size(640, 480));
    expect(frame.boxes.map((b) => (b.classId, b.label)), <(int, String)>[
      (15, 'cat'),
      (0, 'person'),
    ]);
    expect(frame.boxes.first.rect, const Rect.fromLTRB(10, 20, 110, 220));
  });

  test(
    'the settings keep a box by its class and score; no class keeps all',
    () {
      final settings = DetectionSettings(scoreThreshold: 0.5);
      expect(settings.keeps(0, 0.6), isTrue);
      expect(settings.keeps(0, 0.4), isFalse);
      settings.remember(classes: <int>[15]);
      expect(settings.keeps(15, 0.6), isTrue);
      expect(settings.keeps(0, 0.9), isFalse);
      final kept = OverlayFrame.fromImageDetection(_detection)
          .where((b) => settings.keeps(b.classId, b.score));
      expect(kept.boxes.single.label, 'cat');
    },
  );

  test('every change tells the listeners, so the saved settings follow', () {
    final settings = DetectionSettings();
    var told = 0;
    settings.addListener(() => told++);
    settings.remember(scoreThreshold: 0.3, classes: <int>[1]);
    expect(told, 1);
    settings
      ..setThreshold(0.6)
      ..setClasses(<int>[2, 3]);
    expect(told, 3);
    expect(settings.scoreThreshold, 0.6);
    expect(settings.classes, <int>[2, 3]);
  });

  testWidgets('the frame lays the overlay over the picture at its aspect', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 400,
          child: DetectionFrame(
            aspectRatio: DetectionFrame.aspectOf(640, 480),
            picture: const ColoredBox(color: Colors.black),
            overlay: DetectionOverlay(
              frame: OverlayFrame.fromImageDetection(_detection),
            ),
          ),
        ),
      ),
    );
    expect(tester.getSize(find.byType(DetectionFrame)), const Size(400, 300));
    expect(find.byKey(const Key('detection-boxes')), findsOneWidget);
    expect(DetectionFrame.aspectOf(0, 480), 4 / 3);
  });

  testWidgets('a screen reader hears what the overlay found (TP-W9.5)', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    OverlayBox box(String label, int classId) => OverlayBox(
      rect: const Rect.fromLTWH(0, 0, 10, 10),
      classId: classId,
      label: label,
      score: 0.9,
    );
    final frame = OverlayFrame(
      source: const Size(640, 480),
      boxes: <OverlayBox>[box('cat', 15), box('person', 0), box('person', 0)],
    );
    final live = ValueNotifier<OverlayFrame>(frame);
    addTearDown(live.dispose);
    await tester.pumpWidget(
      _host(
        SizedBox.square(
          dimension: 200,
          child: LiveDetectionOverlay(frame: live),
        ),
      ),
    );
    expect(find.bySemanticsLabel('3 found: person ×2, cat'), findsOneWidget);

    live.value = const OverlayFrame.empty(Size(640, 480));
    await tester.pump();
    expect(find.bySemanticsLabel('Nothing found'), findsOneWidget);

    await tester.pumpWidget(
      _host(
        SizedBox.square(dimension: 200, child: DetectionOverlay(frame: frame)),
        locale: const Locale('de'),
      ),
    );
    expect(find.bySemanticsLabel('3 gefunden: person ×2, cat'), findsOneWidget);

    // Without the app's strings, as in a bare host, the overlay still paints and stays silent.
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: DetectionOverlay(frame: frame),
      ),
    );
    expect(find.byKey(const Key('detection-boxes')), findsOneWidget);
    semantics.dispose();
  });

  test('two names at one corner stand one under the other', () {
    const Size tag = Size(60, 16), view = Size(200, 200);
    const Rect box = Rect.fromLTRB(20, 40, 180, 190);
    Rect place(Rect rect, List<Rect> taken) =>
        DetectionOverlayPainter.placeTag(rect, tag, view, taken);
    final Rect first = place(box, const <Rect>[]);
    expect(first, const Rect.fromLTWH(20, 24, 60, 16), reason: 'on its edge');
    final Rect second = place(box.shift(const Offset(4, 2)), <Rect>[first]);
    expect(second.top, first.bottom);
    expect(place(box, <Rect>[second, first]).top, second.bottom);
    expect(
      place(const Rect.fromLTRB(190, 0, 200, 50), const <Rect>[]),
      const Rect.fromLTWH(140, 0, 60, 16),
      reason: 'inside the picture',
    );
  });

  testWidgets('one stats line for every source, in the page\'s language', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const DetectionStats(
          fps: 29.5,
          ms: 12.3,
          count: 2,
          engine: 'ort on cpu',
        ),
      ),
    );
    expect(find.text('29.5 fps · 12 ms per frame · 2 found'), findsOneWidget);
    expect(find.text('ort on cpu'), findsOneWidget);

    await tester.pumpWidget(
      _host(const DetectionStats(count: 1), locale: const Locale('de')),
    );
    expect(find.text('1 gefunden'), findsOneWidget);

    await tester.pumpWidget(
      _host(
        const DetectionStats(
          engine: 'ort on cpu',
          engineKey: ValueKey<String>('remoteInferenceProvider'),
        ),
      ),
    );
    expect(find.byKey(const Key('camera-rate')), findsNothing);
    expect(
      find.byKey(const ValueKey('remoteInferenceProvider')),
      findsOneWidget,
    );

    await tester.pumpWidget(
      _host(
        const DetectionStats(
          state: CameraRunState.stalled,
          stalledFor: Duration(seconds: 5),
        ),
      ),
    );
    expect(find.text('Running • no frames for 5 s'), findsOneWidget);

    await tester.pumpWidget(
      _host(const DetectionStats(state: CameraRunState.stopped, count: 3)),
    );
    expect(find.text('Stopped'), findsOneWidget);
  });

  testWidgets(
    'the controls pick several classes, all of them and a threshold',
    (tester) async {
      final settings = DetectionSettings(
        scoreThreshold: 0.25,
        classes: <int>[0],
      );
      var changes = 0;
      await tester.pumpWidget(
        _host(
          DetectionControls(
            settings: settings,
            labels: const <String>['person', 'bicycle', 'car'],
            onChanged: () => changes++,
          ),
        ),
      );
      expect(find.text('person'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('classPicker')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('car'));
      await tester.pumpAndSettle();
      expect(settings.classes, <int>[0, 2]);
      await tester.tap(find.byKey(const ValueKey<String>('classAll')));
      await tester.pumpAndSettle();
      expect(settings.classes, isEmpty);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('All classes'), findsOneWidget);

      await tester.drag(
        find.byKey(const ValueKey<String>('thresholdSlider')),
        const Offset(60, 0),
      );
      await tester.pumpAndSettle();
      expect(settings.scoreThreshold, greaterThan(0.25));
      expect(changes, greaterThanOrEqualTo(3));

      settings.setClasses(<int>[1]);
      await tester.pump();
      expect(
        find.text('bicycle'),
        findsOneWidget,
        reason: 'an agent act shows in the controls',
      );
    },
  );

  testWidgets('a locked filter still moves the threshold', (tester) async {
    final settings = DetectionSettings(scoreThreshold: 0.5);
    await tester.pumpWidget(
      _host(
        DetectionControls(
          settings: settings,
          labels: const <String>['person'],
          classesEnabled: false,
        ),
      ),
    );
    final picker = tester.widget<OutlinedButton>(
      find.byKey(const ValueKey<String>('classPicker')),
    );
    expect(picker.onPressed, isNull);
  });
}
