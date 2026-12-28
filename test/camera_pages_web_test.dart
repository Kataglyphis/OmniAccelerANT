// The camera's pages as a browser builds them, which the tests on the VM never see: one heading, and the modes the build serves.
@TestOn('browser')
library;

import 'package:anthology/Pages/Footer/footer.dart';
import 'package:anthology/app_attributes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/CameraSettingsPage/camera_settings_page.dart';
import 'package:omni_accelerant/Pages/ImageDetectionPage/image_detection_page.dart';
import 'package:omni_accelerant/Pages/StreamPage/hosted_stream_page.dart';
import 'package:omni_accelerant/Pages/StreamPage/stream_page.dart';
import 'package:omni_accelerant/Pages/StreamPage/webrtc_view.dart';
import 'package:omni_accelerant/app_target.dart';
import 'package:omni_accelerant/src/rust/frb_generated.dart';

import 'support/fake_detector_labels.dart';
import 'support/gst_signalling_stand_in.dart';
import 'support/image_page_app.dart';
import 'support/page_checks.dart';

const String _url = 'ws://signalling.test/webrtc-ws';

typedef _Page = Widget Function(AppAttributes appAttributes, Footer footer);

Widget _live(AppAttributes app, Footer footer) => StreamPage(
  appAttributes: app,
  footer: footer,
  webrtcSettings: webrtcTestSettings(_url),
);

Widget _ownCamera(AppAttributes app, Footer footer) =>
    HostedStreamPage(appAttributes: app, footer: footer);

Widget _photo(AppAttributes app, Footer footer) =>
    ImageDetectionPage(appAttributes: app, footer: footer);

Widget _settings(AppAttributes app, Footer footer) =>
    CameraSettingsPage(appAttributes: app, footer: footer);

/// Each browser build's camera pages, by the word that is chosen on them.
const Map<AppTarget, Map<String, _Page>> _pages =
    <AppTarget, Map<String, _Page>>{
      AppTarget.web: <String, _Page>{
        'Live': _live,
        'Photo': _photo,
        'Settings': _settings,
      },
      AppTarget.hosted: <String, _Page>{'Live': _ownCamera, 'Photo': _photo},
      AppTarget.board: <String, _Page>{'Live': _live, 'Settings': _settings},
    };

void main() {
  // The live page's controller and its playback poll outlive the page, which the automated binding would refuse.
  LiveTestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    RustLib.initMock(api: FakeDetectorLabelsApi());
    await installSignallingStandIn(_url);
  });

  for (final MapEntry(key: target, value: pages) in _pages.entries) {
    for (final MapEntry(key: mode, value: page) in pages.entries) {
      for (final double width in const <double>[360, 1280]) {
        testWidgets(
          '${target.name}: $mode has one heading at ${width.toInt()} px and offers ${pages.keys.join(', ')}',
          (tester) async {
            final Size window = Size(width, 1600);
            // The live binding lays out in a surface of its own; the view's size only reaches MediaQuery.
            await tester.binding.setSurfaceSize(window);
            addTearDown(() => tester.binding.setSurfaceSize(null));
            await pumpImagePage(tester, page, target: target, size: window);
            await tester.pump(const Duration(milliseconds: 100));
            expect(tester.takeException(), isNull);
            expect(headingsOnScreen(tester), <String>['Camera']);
            expect(modesOffered(tester, 'cameraMode'), pages.keys);
            expect(chosenMode(tester, 'cameraMode'), mode);
            // Under ObservANT's picture the visitor's own camera needs a title; alone on its page it has the heading.
            expect(
              find.text('Your camera'),
              page == _live ? findsOneWidget : findsNothing,
            );
            // The stream starts by itself: the switch must not have put a step before it.
            expect(
              find.byType(WebRTCView),
              page == _live ? findsOneWidget : findsNothing,
            );
            expect(tester.getSize(find.byType(Scaffold)).width, width);
            await tester.pumpWidget(const SizedBox());
          },
        );
      }
    }
  }
}
