import 'package:flutter_test/flutter_test.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/native_model_store.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_memory.dart';
import 'package:omni_accelerant/src/knowledge/meaning_model.dart';
import 'package:omni_accelerant/src/rust/api/knowledge.dart';
import 'package:omni_accelerant/src/rust/api/text_models.dart';

import 'fake_knowledge.dart';
import 'fake_models.dart';
import 'files_page.dart';

/// An index that says the same about the meaning, whatever it was opened with.
class MeaningIndex extends FakeKnowledge {
  MeaningIndex(this.says, {int waiting = 0})
    : super(
        begun: true,
        holds: <KnowledgeSource>[readFolder(waiting: waiting)],
      );

  KnowledgeMeaning says;

  @override
  Future<KnowledgeMeaning> meaning() async => says;
}

KnowledgeMeaning meaningIs(
  KnowledgeMeaningState state, {
  int passages = 37000,
  int understood = 0,
}) => KnowledgeMeaning(
  state: state,
  passages: passages,
  understood: understood,
  failed: 0,
);

/// What an earlier run left: the app's own model is wanted.
FakeTextStore wishedMeaning({bool stopped = false}) => FakeTextStore(
  KnowledgeMemory(
    stopped: stopped,
    meaning: insideModel(meaningEntry),
  ).encode(),
);

/// What an earlier run left: a model of Ollama does it.
FakeTextStore meaningOfOllama() => FakeTextStore(
  const KnowledgeMemory(
    meaning: KnowledgeMeaningModel(
      baseUrl: 'http://127.0.0.1:11434',
      model: 'bge-m3:latest',
    ),
  ).encode(),
);

/// The folder of the unpacked model; the fakes ask the disk for nothing in it.
const String meaningDir = '/models/meaning/meaning-cpu';

/// How a page of the search by meaning begins, and what happens on it.
typedef MeaningState = ({
  FakeKnowledge Function() index,
  FakeTextStore Function()? kept,
  bool here,
  Future<void> Function(FilesPage page, FakeModels core)? happens,
});

FakeKnowledge _off() => MeaningIndex(meaningIs(KnowledgeMeaningState.off));

/// The store of the models that talk, while it downloads one.
NativeModelStore? _other;

void _endOther() {
  _other?.dispose();
  _other = null;
}

Future<void> _fetch(FilesPage page) async {
  await page.reader.setMeaning(on: true);
  page.reader.meaningModel.fetch().ignore();
  await page.settle();
}

/// Every state of the search by meaning that a person can meet.
final Map<String, MeaningState> meaningStates = <String, MeaningState>{
  'meaning off': (index: _off, kept: null, here: false, happens: null),
  'meaning offered': (
    index: _off,
    kept: null,
    here: false,
    happens: (FilesPage page, _) => page.reader.setMeaning(on: true),
  ),
  'meaning offered, with a full disk': (
    index: () => _off()..free = 500000000,
    kept: null,
    here: false,
    happens: (FilesPage page, _) => page.reader.setMeaning(on: true),
  ),
  'meaning downloading': (
    index: _off,
    kept: null,
    here: false,
    happens: (FilesPage page, FakeModels core) async {
      await _fetch(page);
      core.progress(100000000);
    },
  ),
  'meaning waiting for another download': (
    index: _off,
    kept: null,
    here: false,
    happens: (FilesPage page, _) async {
      final NativeModelStore talking = NativeModelStore(
        root: () async => '/llm',
      );
      addTearDown(_endOther);
      _other = talking;
      await talking.load();
      talking.download(talkingEntry).ignore();
      await _fetch(page);
    },
  ),
  'meaning ending its download': (
    index: _off,
    kept: null,
    here: false,
    happens: (FilesPage page, FakeModels core) async {
      core.lingers = true;
      await _fetch(page);
      page.reader.meaningModel.cancel();
    },
  ),
  'meaning not downloaded': (
    index: _off,
    kept: null,
    here: false,
    happens: (FilesPage page, FakeModels core) async {
      await _fetch(page);
      core.fail(TextModelFailureKind.unreachable);
    },
  ),
  'meaning gone since the last start': (
    index: _off,
    kept: wishedMeaning,
    here: false,
    happens: null,
  ),
  'meaning damaged': (
    index: () => _off()..refuses['open'] = refusal(KnowledgeFailureKind.model),
    kept: wishedMeaning,
    here: true,
    happens: null,
  ),
  'meaning after the reading': (
    index: () =>
        MeaningIndex(meaningIs(KnowledgeMeaningState.making), waiting: 20),
    kept: wishedMeaning,
    here: true,
    happens: (FilesPage page, _) async =>
        page.index.tell(handled: 1234, total: 123456, secondsLeft: 7200),
  ),
  'meaning preparing': (
    index: () => MeaningIndex(meaningIs(KnowledgeMeaningState.making)),
    kept: wishedMeaning,
    here: true,
    happens: (FilesPage page, _) async =>
        page.index.tell(handled: 1200, total: 37000, secondsLeft: 2900),
  ),
  'meaning stopped': (
    index: () =>
        MeaningIndex(meaningIs(KnowledgeMeaningState.making, understood: 1200)),
    kept: () => wishedMeaning(stopped: true),
    here: true,
    happens: null,
  ),
  'meaning ready': (
    index: () =>
        MeaningIndex(meaningIs(KnowledgeMeaningState.ready, understood: 37000)),
    kept: wishedMeaning,
    here: true,
    happens: null,
  ),
  'meaning off, with its model': (
    index: _off,
    kept: null,
    here: true,
    happens: null,
  ),
  'meaning by Ollama': (
    index: () =>
        MeaningIndex(meaningIs(KnowledgeMeaningState.ready, understood: 37000)),
    kept: meaningOfOllama,
    here: false,
    happens: null,
  ),
};

/// The page in the [state] before anything happens on it.
FilesPage meaningPage(
  WidgetTester tester,
  FakeModels core,
  MeaningState state,
) {
  _endOther();
  core.reset();
  if (state.here) core.installed[meaningEntry.file] = meaningDir;
  return FilesPage(
    tester,
    state.index(),
    kept: state.kept?.call(),
    meaning: meaningStore(),
  );
}
