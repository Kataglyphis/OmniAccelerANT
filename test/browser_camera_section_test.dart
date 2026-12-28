import 'package:anthology/material_compatibility.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'dart:typed_data';

import 'package:omni_accelerant/Pages/ImageDetectionPage/camera_detection_view.dart';
import 'package:omni_accelerant/Pages/ImageDetectionPage/detector_backend_picker.dart';
import 'package:omni_accelerant/Pages/StreamPage/browser_camera_section.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/camera/local_camera_api.dart';
import 'package:omni_accelerant/src/camera_view/detection_controls.dart';
import 'package:omni_accelerant/src/inference/inference_backend.dart';
import 'package:omni_accelerant/src/inference/text_engine.dart';
import 'package:omni_accelerant/src/rust/frb_generated.dart';

import 'support/fake_detector_labels.dart';

Widget _host(Widget child, {Brightness brightness = Brightness.dark}) =>
    MaterialApp(
      theme: ThemeData(brightness: brightness),
      builder: anthologyMaterialBuilder,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...anthologyLocalizationsDelegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('de'),
      home: Scaffold(body: SingleChildScrollView(child: child)),
    );

/// A worker that answers nothing but knows whether it was ended.
class _Backend implements InferenceBackend {
  bool disposed = false;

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
  Future<InferenceProbe> classNames() async => const InferenceProbe();

  @override
  Future<InferenceProbe> detectFrame(
    CameraFrame frame, {
    required double threshold,
  }) async => const InferenceProbe();

  @override
  void dispose() => disposed = true;
}

void main() {
  setUpAll(() => RustLib.initMock(api: FakeDetectorLabelsApi()));

  testWidgets(
    'the section titles the camera and keeps the browser settings across pages',
    (tester) async {
      await tester.pumpWidget(_host(const BrowserCameraSection()));
      await tester.pump();
      expect(find.text('Deine Kamera'), findsOneWidget);
      final view = tester.widget<CameraDetectionView>(
        find.byType(CameraDetectionView),
      );
      expect(view.settings, same(browserDetectionSettings));
      expect(browserDetectionSettings.scoreThreshold, fakeStartScore);
      expect(find.byKey(const Key('camera-start')), findsOneWidget);
      expect(
        find.byType(DetectionControls),
        findsNothing,
        reason: 'there is no picture yet to filter',
      );
      // Leaving the page ends the worker the section started.
      await tester.pumpWidget(_host(const SizedBox()));
    },
  );

  testWidgets('a section that is all the page shows leaves the title to it', (
    tester,
  ) async {
    await tester.pumpWidget(_host(const BrowserCameraSection(titled: false)));
    await tester.pump();
    expect(find.text('Deine Kamera'), findsNothing);
    expect(find.byKey(const Key('camera-start')), findsOneWidget);
    await tester.pumpWidget(_host(const SizedBox()));
  });

  // The web build's own section on the live page, which the VM layout contract never renders (TP-W9.5).
  for (final Brightness brightness in Brightness.values) {
    testWidgets(
      'the section meets the guidelines in the ${brightness.name} theme',
      (tester) async {
        final SemanticsHandle semantics = tester.ensureSemantics();
        await tester.pumpWidget(
          _host(const BrowserCameraSection(), brightness: brightness),
        );
        await tester.pump();
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await tester.pumpWidget(_host(const SizedBox()));
        semantics.dispose();
      },
    );
  }

  testWidgets(
    'another detector choice restarts the camera on a fresh worker (TP-W4.4)',
    (tester) async {
      addTearDown(() => browserDetectorBackend.value = BrowserTextBackend.auto);
      final made = <(BrowserTextBackend, _Backend)>[];
      await tester.pumpWidget(
        _host(
          BrowserCameraSection(
            createBackend: (detector) {
              final backend = _Backend();
              made.add((detector, backend));
              return backend;
            },
          ),
        ),
      );
      await tester.pump();
      expect(made.single.$1, BrowserTextBackend.auto);
      final before = tester.state(find.byType(CameraDetectionView));

      await tester.tap(find.text('Technische Details'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('detector-backend')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('CPU (WebAssembly)').last);
      await tester.pumpAndSettle();
      expect(made.map((m) => m.$1), [
        BrowserTextBackend.auto,
        BrowserTextBackend.cpu,
      ]);
      expect(made.first.$2.disposed, isTrue);
      expect(browserDetectorBackend.value, BrowserTextBackend.cpu);
      final view = tester.widget<CameraDetectionView>(
        find.byType(CameraDetectionView),
      );
      expect(view.backend, same(made.last.$2));
      expect(
        tester.state(find.byType(CameraDetectionView)),
        isNot(same(before)),
        reason: 'the running camera stops with the worker it used',
      );

      // A section opened later starts on the same choice.
      await tester.pumpWidget(_host(const SizedBox()));
      expect(made.last.$2.disposed, isTrue);
      await tester.pumpWidget(
        _host(
          BrowserCameraSection(
            createBackend: (detector) {
              made.add((detector, _Backend()));
              return made.last.$2;
            },
          ),
        ),
      );
      expect(made.last.$1, BrowserTextBackend.cpu);
      await tester.pumpWidget(_host(const SizedBox()));
    },
  );
}
