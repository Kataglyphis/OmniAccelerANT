import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/StreamPage/detection_status.dart';
import 'package:omni_accelerant/Pages/StreamPage/hosted_stream_page.dart';
import 'package:omni_accelerant/Pages/StreamPage/observant_panels.dart';
import 'package:omni_accelerant/Pages/StreamPage/visit_questions.dart';
import 'package:omni_accelerant/app_target.dart';

import 'support/image_page_app.dart';

void main() {
  testWidgets(
    'the public site opens on the visitor\'s own camera and waits for no stream',
    (tester) async {
      await pumpImagePage(
        tester,
        (appAttributes, footer) =>
            HostedStreamPage(appAttributes: appAttributes, footer: footer),
        target: AppTarget.hosted,
      );
      await tester.pump();
      expect(find.text('Camera'), findsOneWidget);
      expect(
        find.text('Your camera'),
        findsNothing,
        reason: 'the page shows nothing else, so its heading says it',
      );
      expect(find.byKey(const Key('camera-start')), findsOneWidget);
      expect(find.byType(DetectionStatusLine), findsNothing);
    },
  );

  test('another site\'s page offers nothing ObservANT would refuse it', () {
    DetectionStatusLine status(List<Widget> panels) =>
        panels.whereType<DetectionStatusLine>().single;
    final own = observantPanels(own: true);
    final other = observantPanels(own: false);
    expect(status(own).saveSettings, isNotNull);
    expect(own.whereType<VisitQuestionsPanel>(), hasLength(1));
    expect(status(other).saveSettings, isNull);
    expect(other.whereType<VisitQuestionsPanel>(), isEmpty);
  });
}
