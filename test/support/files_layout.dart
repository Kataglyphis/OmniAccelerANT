import 'package:anthology_test_support/app_contracts.dart' show appGuidelines;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/playground_settings.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';

import 'files_page.dart';

/// One test for each width and size of text: the [state] that [happens] on a page of [open] fits, reads and is named for
/// a screen reader, in each theme and language.
void checkLayout(
  String state,
  FilesPage Function(WidgetTester tester) open, {
  Future<void> Function(FilesPage page)? happens,
  PlaygroundSettings settings = modelHere,
}) {
  for (final (Size size, double scale) in const <(Size, double)>[
    (Size(360, 5000), 1),
    (Size(360, 12000), 2),
    (Size(800, 5000), 1),
    (Size(800, 10000), 2),
    (Size(1264, 5000), 1),
    (Size(1264, 9000), 2),
  ]) {
    testWidgets('$state at ${size.width.toInt()} px, text x$scale', (
      tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      for (final Brightness brightness in Brightness.values) {
        for (final Locale language in AppLocalizations.supportedLocales) {
          final String here = '$language, ${brightness.name}';
          final FilesPage page = open(tester);
          await page.open(
            size: size,
            locale: language,
            brightness: brightness,
            settings: settings,
          );
          await happens?.call(page);
          await page.settle();
          expect(tester.takeException(), isNull, reason: here);
          for (final AccessibilityGuideline rule in appGuidelines) {
            await expectLater(tester, meetsGuideline(rule), reason: here);
          }
          await tester.pumpWidget(const SizedBox());
          // One that runs on would keep the next page's waiting.
          page.reader.meaningModel.store?.cancel();
          page.reader.scanModel.store?.cancel();
          await tester.pump();
        }
      }
      semantics.dispose();
    });
  }
}
