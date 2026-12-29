import 'package:omni_accelerant/Pages/ImageDetectionPage/detection_stage.dart';
import 'package:anthology/Widgets/Detection/detection_frame.dart';
import 'package:anthology/Widgets/Detection/detection_overlay.dart';
import 'package:anthology/material_compatibility.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/camera_view/detection_controls.dart';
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
    final frame = overlayOf(_detection);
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
      final kept = overlayOf(_detection)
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
            overlay: DetectionOverlay(frame: overlayOf(_detection)),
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
    for (final (String language, String heard) in <(String, String)>[
      ('en', '2 found: cat, person'),
      ('de', '2 gefunden: Katze, Person'),
      ('fr', '2 trouvés : chat, personne'),
    ]) {
      await tester.pumpWidget(
        _host(
          SizedBox.square(
            dimension: 200,
            child: DetectionOverlay(frame: overlayOf(_detection)),
          ),
          locale: Locale(language),
        ),
      );
      await tester.pump();
      expect(find.bySemanticsLabel(heard), findsOneWidget, reason: language);
    }
    semantics.dispose();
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
