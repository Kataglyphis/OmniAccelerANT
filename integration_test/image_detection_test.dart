import 'dart:io' show Directory, File, Platform;

import 'package:anthology/Media/Files/file_actions.dart';
import 'package:anthology/Widgets/Detection/detection_overlay.dart';
import 'package:anthology_test_support/fake_file_actions.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/ImageDetectionPage/image_detection_page.dart';
import 'package:omni_accelerant/Pages/ImageDetectionPage/native_image_detection_page.dart';
import 'package:omni_accelerant/main.dart';

import 'support/rust_lib.dart';
import '../test/support/fake_update_check.dart';

/// OxidANT's photo; the Linux lane passes it as a define, Windows drives the container's build on the host through its environment.
final String _photo = () {
  const define = String.fromEnvironment('KATAGLYPHIS_DETECT_IMAGE');
  final path = define.isNotEmpty
      ? define
      : Platform.environment['KATAGLYPHIS_DETECT_IMAGE'] ?? '';
  return path.isNotEmpty
      ? path
      : '${Directory.current.path}/third_party/OxidANT/crates/inference/tests/fixtures/two_cats.jpg';
}();

/// Opens the photo page, taps [button] and gives the boxes it then draws.
Future<List<OverlayBox>> _boxesAfter(
  WidgetTester tester,
  Key button, {
  FileActions? files,
}) async {
  await tester.pumpWidget(
    FileActionsScope(
      actions: files ?? defaultFileActions,
      child: App(updateCheck: fakeUpdateCheck()),
    ),
  );
  await tester.pumpAndSettle();

  GoRouter.of(tester.element(find.byType(Scaffold).first))
      .go(imageDetectionRoute);
  await tester.pumpAndSettle();
  expect(find.byType(NativeImageDetectionPage), findsOneWidget);

  await tester.tap(find.byKey(button));
  final Finder summary = find.byKey(const Key('detection-summary'));
  final DateTime deadline = DateTime.now().add(const Duration(seconds: 60));
  while (summary.evaluate().isEmpty &&
      find.byKey(const Key('detection-error')).evaluate().isEmpty) {
    if (DateTime.now().isAfter(deadline)) {
      fail('no detection in 60 s');
    }
    await tester.pump(const Duration(milliseconds: 100));
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }
  expect(find.byKey(const Key('detection-error')), findsNothing);
  debugPrint(tester.widget<Text>(summary).data);
  return tester
      .widget<DetectionOverlay>(find.byType(DetectionOverlay))
      .frame
      .boxes;
}

/// The native photo page in the real app: a picture through the Rust core's detectRgba; the fake answers the dialog Xvfb cannot drive.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await initRustLibOnce();
  });

  testWidgets('the native photo page finds two cats in OxidANT\'s photo', (
    WidgetTester tester,
  ) async {
    expect(File(_photo).existsSync(), isTrue, reason: 'no photo at $_photo');
    final files = FakeFileActions(
      picked: (name: 'two_cats.jpg', bytes: File(_photo).readAsBytesSync()),
    );
    final boxes = await _boxesAfter(
      tester,
      const Key('detection-pick'),
      files: files,
    );
    expect(files.picks.single.extensions, contains('jpg'));
    // The photo's own bar, as --detect-check's: two cats at 40 % or more.
    expect(
      boxes.where((box) => box.label == 'cat' && box.score >= 0.4).length,
      greaterThanOrEqualTo(2),
    );
  }, skip: !(Platform.isLinux || Platform.isWindows));

  testWidgets('the example picture shows one box per cat', (
    WidgetTester tester,
  ) async {
    final boxes = await _boxesAfter(tester, const Key('detection-example'));
    expect(boxes.map((box) => box.label), <String>['cat', 'cat']);
  }, skip: !(Platform.isLinux || Platform.isWindows));
}
