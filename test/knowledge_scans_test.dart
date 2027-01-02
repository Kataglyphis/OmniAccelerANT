// The model that reads scanned pages: when it is fetched, when it gets its turn and what ends it, against a scripted core.
@TestOn('vm')
library;

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_controller.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_memory.dart';
import 'package:omni_accelerant/src/knowledge/meaning_model.dart';
import 'package:omni_accelerant/src/knowledge/model_switch.dart';
import 'package:omni_accelerant/src/rust/api/knowledge.dart';
import 'package:omni_accelerant/src/rust/frb_generated.dart';

import 'support/fake_knowledge.dart';
import 'support/fake_models.dart';

const String _dir = '/models/scans/scans-onnx';
const String _readScans = 'scans $_dir';

Future<void> _settle() => pumpEventQueue(times: 50);

void main() {
  final FakeModels core = FakeModels();
  late FakeKnowledge index;
  late FakeTextStore kept;

  setUpAll(() => RustLib.initMock(api: core));
  setUp(() {
    core.reset();
    index = FakeKnowledge(begun: true, holds: <KnowledgeSource>[readFolder()])
      ..scans = 214;
    kept = FakeTextStore();
  });

  Future<KnowledgeController> reader() async {
    final KnowledgeController it = KnowledgeController(
      client: index,
      memory: KnowledgeMemoryStore(kept),
      meaningStore: meaningStore(),
      scanStore: scanStore(),
      exitPatience: const Duration(milliseconds: 50),
      now: () => DateTime(2026, 12, 30, 12),
    );
    await it.show();
    return it;
  }

  /// An earlier run left the switch on and the model here; with [meaning] the same for the search by meaning.
  void wished({bool scans = true, bool meaning = false}) {
    core.installed[scanEntry.file] = _dir;
    if (meaning) core.installed[meaningEntry.file] = '/models/meaning';
    kept.saved = KnowledgeMemory(
      scans: scans,
      meaning: meaning ? insideModel(meaningEntry) : null,
    ).encode();
  }

  KnowledgeMemory remembered() => KnowledgeMemory.decode(kept.saved ?? '{}');

  test('nothing is fetched or read before somebody asks', () async {
    final KnowledgeController it = await reader();
    expect(it.scansWaiting, 214);
    expect(it.scanModel.step, ModelStep.off);
    await it.setScans(on: true);
    expect(it.scanModel.step, ModelStep.offered);
    expect(core.log, isEmpty);
    expect(index.calls, <String>['open']);
    expect(remembered().scans, isFalse);
  });

  test('the download leads to the reading of the pages', () async {
    final KnowledgeController it = await reader();
    await it.setScans(on: true);
    final Future<void> fetched = it.scanModel.fetch();
    await _settle();
    expect(core.log, <String>['download ${scanEntry.name}']);
    core.done(_dir);
    await fetched;
    expect(index.calls, <String>['open', _readScans]);
    expect(it.scanModel.step, ModelStep.used);
    expect(remembered().scans, isTrue);
  });

  test('the other files come first, and the search by meaning last', () async {
    wished(meaning: true);
    index.held = <KnowledgeSource>[readFolder(waiting: 20)];
    final KnowledgeController it = await reader();
    expect(index.running, KnowledgeJobKind.read);
    await index.end(holds: <KnowledgeSource>[readFolder()]);
    await _settle();
    expect(index.running, KnowledgeJobKind.scans);
    index.scans = 0;
    await index.end();
    await _settle();
    expect(index.running, KnowledgeJobKind.understand);
    expect(it.scanFailure, isNull);
  });

  test('preparing makes room for pages that somebody wants read', () async {
    wished(scans: false, meaning: true);
    final KnowledgeController it = await reader();
    expect(index.running, KnowledgeJobKind.understand);
    await it.setScans(on: true);
    expect(index.calls.last, 'stop');
    await index.end(state: KnowledgeJobState.stopped);
    await _settle();
    expect(index.running, KnowledgeJobKind.scans);
  });

  test('a count interrupts it, and it goes on by itself', () async {
    wished();
    final KnowledgeController it = await reader();
    expect(index.running, KnowledgeJobKind.scans);
    unawaited(it.lookAgain(1));
    await _settle();
    expect(index.calls.last, 'stop');
    await index.end(state: KnowledgeJobState.stopped);
    await _settle();
    expect(index.running, KnowledgeJobKind.look);
    await index.end();
    await _settle();
    expect(index.running, KnowledgeJobKind.scans);
  });

  test('off ends the reading, keeps the model and the other wish', () async {
    wished(meaning: true);
    final KnowledgeController it = await reader();
    await it.setScans(on: false);
    expect(index.calls.last, 'stop');
    await index.end(state: KnowledgeJobState.stopped);
    await _settle();
    expect(index.running, KnowledgeJobKind.understand);
    expect((it.scanModel.step, it.scanModel.isHere), (ModelStep.off, true));
    expect(
      (remembered().scans, remembered().meaning),
      (false, insideModel(meaningEntry)),
    );
  });

  test(
    'a stop holds over the end of the app, until somebody goes on',
    () async {
      wished();
      final KnowledgeController it = await reader();
      await it.stop();
      await index.end(state: KnowledgeJobState.stopped);
      await _settle();
      expect(index.running, isNull);
      expect((remembered().stopped, remembered().scans), (true, true));
      await it.goOn();
      expect(index.running, KnowledgeJobKind.scans);
    },
  );

  test(
    'a model that does not run is named, and the words still work',
    () async {
      wished();
      final KnowledgeController it = await reader();
      await index.end(
        state: KnowledgeJobState.failed,
        failure: refusal(KnowledgeFailureKind.model),
      );
      await _settle();
      expect(it.scanFailure?.kind, KnowledgeFailureKind.model);
      expect((it.failure, it.canAsk), (null, true));
      expect(index.running, isNull, reason: 'it does not try for ever');
    },
  );

  test('a build without the model keeps quiet about it', () async {
    final KnowledgeController it = KnowledgeController(
      client: index,
      memory: KnowledgeMemoryStore(kept),
      now: () => DateTime(2026, 12, 30, 12),
    );
    await it.show();
    expect((it.scanModel.entry, it.scanModel.step), (null, ModelStep.off));
  });
}
