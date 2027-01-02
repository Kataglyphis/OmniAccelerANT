import 'package:flutter_test/flutter_test.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_memory.dart';
import 'package:omni_accelerant/src/rust/api/knowledge.dart';

import 'fake_knowledge.dart';
import 'fake_models.dart';
import 'files_page.dart';

/// The folder of the unpacked model; the fakes ask the disk for nothing in it.
const String scanDir = '/models/scans/scans-onnx';

/// How a page with scanned pages begins, and what happens on it.
typedef ScanState = ({
  int pages,
  bool on,
  bool stopped,
  bool here,
  Future<void> Function(FilesPage page, FakeModels core)? happens,
});

/// Every state of the scanned pages that a person can meet.
final Map<String, ScanState> scanStates = <String, ScanState>{
  'scans off': (
    pages: 1214,
    on: false,
    stopped: false,
    here: false,
    happens: null,
  ),
  'scans offered': (
    pages: 1214,
    on: false,
    stopped: false,
    here: false,
    happens: (FilesPage page, _) => page.reader.setScans(on: true),
  ),
  'scans downloading': (
    pages: 1,
    on: false,
    stopped: false,
    here: false,
    happens: (FilesPage page, FakeModels core) async {
      await page.reader.setScans(on: true);
      page.reader.scanModel.fetch().ignore();
      await page.settle();
      core.progress(30000000, of: scanBytes);
    },
  ),
  'scans gone since the last start': (
    pages: 1214,
    on: true,
    stopped: false,
    here: false,
    happens: null,
  ),
  'scans being read': (
    pages: 1214,
    on: true,
    stopped: false,
    here: true,
    happens: (FilesPage page, _) async =>
        page.index.tell(handled: 200, total: 1214, secondsLeft: 1300),
  ),
  'scans resting': (
    pages: 1214,
    on: true,
    stopped: false,
    here: true,
    happens: (FilesPage page, _) async => page.index.tell(
      state: KnowledgeJobState.paused,
      handled: 200,
      total: 1214,
    ),
  ),
  'scans stopped': (
    pages: 1214,
    on: true,
    stopped: true,
    here: true,
    happens: null,
  ),
  'scans damaged': (
    pages: 1214,
    on: true,
    stopped: false,
    here: true,
    happens: (FilesPage page, _) => page.index.end(
      state: KnowledgeJobState.failed,
      failure: refusal(KnowledgeFailureKind.model),
    ),
  ),
  'scans read': (pages: 0, on: true, stopped: false, here: true, happens: null),
  'scans off, with its model': (
    pages: 0,
    on: false,
    stopped: false,
    here: true,
    happens: null,
  ),
};

/// The page in the [state] before anything happens on it.
FilesPage scanPage(WidgetTester tester, FakeModels core, ScanState state) {
  core.reset();
  if (state.here) core.installed[scanEntry.file] = scanDir;
  return FilesPage(
    tester,
    FakeKnowledge(begun: true, holds: <KnowledgeSource>[readFolder()])
      ..scans = state.pages,
    kept: FakeTextStore(
      KnowledgeMemory(scans: state.on, stopped: state.stopped).encode(),
    ),
    scans: scanStore(),
  );
}
