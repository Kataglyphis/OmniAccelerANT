import 'package:anthology/material_compatibility.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:omni_accelerant/Pages/ImageDetectionPage/camera_detection_view.dart';
import 'package:omni_accelerant/Pages/StreamPage/browser_camera_section.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/camera_view/detection_controls.dart';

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

void main() {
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
      expect(
        tester.widget<DetectionControls>(find.byType(DetectionControls)).labels,
        isEmpty,
        reason: 'a build without the worker names no class to filter by',
      );
      expect(find.byKey(const Key('camera-start')), findsOneWidget);
      // Leaving the page ends the worker the section started.
      await tester.pumpWidget(_host(const SizedBox()));
    },
  );

  // The web Stream page's own section, which the VM layout contract never renders (TP-W9.5).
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
}
