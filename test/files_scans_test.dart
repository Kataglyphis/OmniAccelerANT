// The page of the scanned pages: who sees the switch, what it says, and what its buttons do.
@TestOn('vm')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/l10n/app_localizations_en.dart';
import 'package:omni_accelerant/src/rust/api/knowledge.dart';
import 'package:omni_accelerant/src/rust/frb_generated.dart';

import 'support/fake_models.dart';
import 'support/files_page.dart';
import 'support/scan_states.dart';

final AppLocalizationsEn _en = AppLocalizationsEn();
final Finder _toggle = find.byKey(const ValueKey<String>('filesScans'));
final Finder _download = find.byKey(
  const ValueKey<String>('filesScansDownload'),
);

void main() {
  final FakeModels core = FakeModels();
  setUpAll(() => RustLib.initMock(api: core));

  Future<FilesPage> open(WidgetTester tester, String state) async {
    final FilesPage page = scanPage(tester, core, scanStates[state]!);
    await page.open();
    await scanStates[state]!.happens?.call(page, core);
    await page.settle();
    return page;
  }

  testWidgets('who has no scanned pages sees no switch', (tester) async {
    final FilesPage page = scanPage(tester, core, (
      pages: 0,
      on: false,
      stopped: false,
      here: false,
      happens: null,
    ));
    await page.open();
    expect(_toggle, findsNothing);
  });

  testWidgets('the switch says how many pages it is about', (tester) async {
    await open(tester, 'scans off');
    expect(tester.widget<SwitchListTile>(_toggle).value, isFalse);
    expect(find.text(_en.filesScansWhat(1214)), findsOneWidget);
    expect(_download, findsNothing);
  });

  testWidgets('on, it names the size, the time and whose model it is', (
    tester,
  ) async {
    final FilesPage page = await open(tester, 'scans off');
    await page.tap(_toggle);
    expect(find.text(_en.filesMeaningNeeds('73\u00A0MB')), findsOneWidget);
    expect(
      find.text(_en.filesScansTime(_en.filesTakesMinutes(25))),
      findsOneWidget,
    );
    expect(find.text(_en.filesScansFrom), findsOneWidget);
    await page.tap(_download);
    expect(core.log, <String>['download ${scanEntry.name}']);
  });

  testWidgets('the card counts pages, and a pause rests them', (tester) async {
    final FilesPage page = await open(tester, 'scans being read');
    expect(find.textContaining(_en.filesScansDone(200, 1214)), findsOneWidget);
    expect(find.text(_en.filesScansReading), findsOneWidget);
    await page.tap(find.text(_en.filesPause));
    expect(page.index.calls.last, 'pause');
  });

  testWidgets('once they are read it asks to check what matters', (
    tester,
  ) async {
    await open(tester, 'scans read');
    expect(find.text(_en.filesScansReady), findsOneWidget);
  });

  testWidgets('stopped, it says how many wait and goes on', (tester) async {
    final FilesPage page = await open(tester, 'scans stopped');
    expect(find.text(_en.filesScansHeld(1214)), findsOneWidget);
    await page.tap(find.text(_en.filesGoOn));
    expect(page.index.running, KnowledgeJobKind.scans);
  });

  testWidgets('a damaged model is fetched anew', (tester) async {
    final FilesPage page = await open(tester, 'scans damaged');
    expect(find.text(_en.filesScansBroken), findsOneWidget);
    await page.tap(find.text(_en.filesTryAgain));
    expect(page.index.running, KnowledgeJobKind.scans);
  });
}
