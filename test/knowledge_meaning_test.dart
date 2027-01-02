// The app's own model for the search by meaning, from the switch to the prepared files, against a scripted core.
@TestOn('vm')
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/native_model_store.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_controller.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_memory.dart';
import 'package:omni_accelerant/src/knowledge/meaning_model.dart';
import 'package:omni_accelerant/src/knowledge/model_switch.dart';
import 'package:omni_accelerant/src/rust/api/knowledge.dart';
import 'package:omni_accelerant/src/rust/api/text.dart' show TextFailureKind;
import 'package:omni_accelerant/src/rust/api/text_models.dart';
import 'package:omni_accelerant/src/rust/frb_generated.dart';

import 'support/fake_knowledge.dart';
import 'support/fake_models.dart';

const KnowledgeMeaningModel _ollamas = KnowledgeMeaningModel(
  baseUrl: 'http://127.0.0.1:11434',
  model: 'bge-m3:latest',
);
const String _dir = '/models/meaning/meaning-cpu';
final String _openOwn = 'open ${meaningEntry.name}';

Future<void> _settle() => pumpEventQueue(times: 50);

/// Notes the folder that each opening names, and holds one back while [openWaits].
class _Index extends FakeKnowledge {
  _Index({int waiting = 0})
    : super(
        begun: true,
        holds: <KnowledgeSource>[readFolder(waiting: waiting)],
      );

  final List<String?> from = <String?>[];
  Completer<void>? openWaits;

  @override
  Future<void> open({KnowledgeMeaningModel? meaning}) async {
    from.add(meaning?.modelDir);
    await openWaits?.future;
    await super.open(meaning: meaning);
  }
}

void main() {
  final FakeModels core = FakeModels();
  late _Index index;
  late FakeTextStore kept;

  setUpAll(() => RustLib.initMock(api: core));
  setUp(() {
    core.reset();
    index = _Index();
    kept = FakeTextStore();
  });

  Future<KnowledgeController> reader({
    NativeModelStore? models,
    Duration patience = const Duration(milliseconds: 50),
  }) async {
    final KnowledgeController it = KnowledgeController(
      client: index,
      memory: KnowledgeMemoryStore(kept),
      meaningStore: models ?? meaningStore(),
      exitPatience: patience,
      now: () => DateTime(2026, 12, 30, 12),
    );
    await it.show();
    return it;
  }

  void wished() =>
      kept.saved = KnowledgeMemory(meaning: insideModel(meaningEntry)).encode();

  KnowledgeMeaningModel? remembered() =>
      KnowledgeMemory.decode(kept.saved ?? '').meaning;

  group('the switch', () {
    test('only offers the download, and changes nothing by itself', () async {
      final KnowledgeController it = await reader();
      expect(it.meaningPossible, isTrue);
      expect(it.meaningStep, ModelStep.off);
      await it.setMeaning(on: true);
      expect(it.meaningStep, ModelStep.offered);
      expect(it.meaningModel.isMissing, isFalse);
      expect(core.log, isEmpty);
      expect(kept.saved, isNull);
      expect(index.calls, <String>['open'], reason: 'the questions go on');
      await it.setMeaning(on: false);
      expect(it.meaningStep, ModelStep.off);
      expect(index.calls, <String>['open'], reason: 'nothing has changed');
    });

    test('is not there where the build runs no model of its own', () async {
      core.meaning = const <TextModelEntry>[];
      final KnowledgeController it = await reader();
      expect((it.meaningPossible, it.offer), (false, null));
    });

    test('offers the model of Ollama only in such a build', () async {
      index.offered = _ollamas;
      expect((await reader()).offer, isNull);
      core.meaning = const <TextModelEntry>[];
      final KnowledgeController it = await reader();
      expect(it.offer, _ollamas);
      await it.setMeaning(on: true);
      expect((remembered(), it.meaningByOllama), (_ollamas, true));
    });

    test('takes a model that is here at once', () async {
      core.installed[meaningEntry.file] = _dir;
      final KnowledgeController it = await reader();
      await it.setMeaning(on: true);
      expect(it.meaningStep, ModelStep.used);
      expect(core.log, isEmpty);
      expect(index.calls, <String>['open', _openOwn, 'understand']);
      expect(index.from.last, _dir);
    });
  });

  group('the download', () {
    test('leads to the preparing, and keeps no folder in mind', () async {
      final KnowledgeController it = await reader();
      await it.setMeaning(on: true);
      final Future<void> fetched = it.meaningModel.fetch();
      await _settle();
      expect(it.meaningStep, ModelStep.fetching);
      expect(remembered(), insideModel(meaningEntry));
      expect((jsonDecode(kept.saved!) as Map<String, Object?>).keys, <String>{
        'stopped',
        'meaningModel',
      }, reason: 'the folder holds the name of the account');
      expect(index.calls, <String>['open']);
      core.done(_dir);
      await fetched;
      expect(it.meaningStep, ModelStep.used);
      expect(index.calls.skip(1), <String>[_openOwn, 'understand']);
      expect(index.from.last, _dir);
    });

    test('waits for the file that is being read, and then reads on', () async {
      index = _Index(waiting: 20);
      final KnowledgeController it = await reader();
      final Future<void> fetched = it.meaningModel.fetch();
      core.done(_dir);
      await _settle();
      expect(index.calls, <String>['open', 'read', 'stop']);
      await index.end(state: KnowledgeJobState.stopped);
      await fetched;
      expect(index.calls.skip(3), <String>[_openOwn, 'read']);
    });

    test('begins once, however often somebody presses', () async {
      final KnowledgeController it = await reader();
      unawaited(it.meaningModel.fetch());
      await it.meaningModel.fetch();
      expect(core.log, <String>['download ${meaningEntry.name}']);
      core.done(_dir);
      await _settle();
    });

    test('that was cancelled is offered again, and forgotten', () async {
      final KnowledgeController it = await reader();
      final Future<void> fetched = it.meaningModel.fetch();
      it.meaningModel.store!.cancel();
      await fetched;
      expect(it.meaningStep, ModelStep.offered);
      expect((it.meaningModel.isMissing, remembered()), (false, null));
    });

    test('that failed stays wished for, and says how much is free', () async {
      final KnowledgeController it = await reader();
      final Future<void> fetched = it.meaningModel.fetch();
      index.free = 1000;
      core.fail(TextModelFailureKind.archive);
      await fetched;
      expect(it.meaningStep, ModelStep.offered);
      expect(it.meaningModel.store!.failure?.kind, TextModelFailureKind.archive);
      expect(it.freeBytes, 1000);
      expect(remembered(), insideModel(meaningEntry));
      await it.setMeaning(on: false);
      await it.setMeaning(on: true);
      expect(it.meaningModel.store!.failure, isNull, reason: 'that is long read');
    });

    test(
      'ends at once when the switch goes off, and nothing follows',
      () async {
        final KnowledgeController it = await reader();
        await it.setMeaning(on: true);
        unawaited(it.meaningModel.fetch());
        await _settle();
        final Future<Object?> off = it.setMeaning(on: false);
        expect(it.meaningStep, ModelStep.off, reason: 'before the core ended');
        await off;
        await _settle();
        expect(core.log.last, 'cancel');
        expect((it.meaningStep, remembered()), (ModelStep.off, null));
        expect(index.calls, <String>['open']);
      },
    );

    test(
      'is used when the switch is on again before the core ended it',
      () async {
        core.lingers = true;
        final KnowledgeController it = await reader();
        await it.setMeaning(on: true);
        unawaited(it.meaningModel.fetch());
        await _settle();
        await it.setMeaning(on: false);
        await it.setMeaning(on: true);
        core.done(_dir);
        await _settle();
        expect(it.meaningStep, ModelStep.used);
        expect(remembered(), insideModel(meaningEntry));
        expect(index.calls.skip(1), <String>[_openOwn, 'understand']);
      },
    );

    test('that was cancelled and comes all the same stays unused', () async {
      core.lingers = true;
      final KnowledgeController it = await reader();
      unawaited(it.meaningModel.fetch());
      core.progress(meaningBytes);
      await _settle();
      it.meaningModel.cancel();
      core.done(_dir);
      await _settle();
      expect((it.meaningStep, it.meaningModel.isHere), (ModelStep.off, true));
      expect(remembered(), isNull);
      expect(index.calls, <String>['open']);
    });

    test('is used after a cancelled one, and after the switch went off and on '
        'again', () async {
      core.lingers = true;
      final KnowledgeController it = await reader();
      unawaited(it.meaningModel.fetch());
      await _settle();
      it.meaningModel.cancel();
      core.fail(TextModelFailureKind.cancelled);
      await _settle();
      unawaited(it.meaningModel.fetch());
      await _settle();
      core.done(_dir);
      await _settle();
      expect(it.meaningStep, ModelStep.used);

      core.installed.clear();
      index = _Index();
      kept = FakeTextStore();
      final KnowledgeController other = await reader();
      unawaited(other.meaningModel.fetch());
      await _settle();
      other.meaningModel.cancel();
      await other.setMeaning(on: false);
      await other.setMeaning(on: true);
      core.done(_dir);
      await _settle();
      expect(other.meaningStep, ModelStep.used);
    });

    test('does not begin into a full disk, and looks again', () async {
      core.lingers = true;
      index.free = 500000000;
      final KnowledgeController it = await reader();
      await it.setMeaning(on: true);
      expect(it.meaningModel.isTooFull, isTrue);
      await it.meaningModel.fetch();
      expect(core.log, isEmpty);
      expect(it.meaningStep, ModelStep.offered);
      index.free = 5000000000;
      unawaited(it.meaningModel.fetch());
      await it.meaningModel.fetch();
      await _settle();
      expect(it.meaningModel.isTooFull, isFalse);
      expect(core.log, <String>['download ${meaningEntry.name}']);
      bool closed = false;
      unawaited(it.close().then((_) => closed = true));
      await pumpEventQueue(times: 5);
      expect(closed, isFalse, reason: 'the second press hides no download');
    });

    test(
      'does not begin for whoever turned the switch off meanwhile',
      () async {
        index.free = 500000000;
        final KnowledgeController it = await reader();
        await it.setMeaning(on: true);
        index.free = 5000000000;
        final Future<void> pressed = it.meaningModel.fetch();
        unawaited(it.setMeaning(on: false));
        await pressed;
        expect(core.log, isEmpty);
        expect(it.meaningStep, ModelStep.off);
      },
    );

    test('sees the room that was made while the switch was off', () async {
      index.free = 500000000;
      final KnowledgeController it = await reader();
      await it.setMeaning(on: true);
      await it.setMeaning(on: false);
      index.free = 5000000000;
      await it.setMeaning(on: true);
      expect(it.meaningModel.isTooFull, isFalse);
    });

    group('that ends while a folder is counted', () {
      Future<KnowledgeController> counting() async {
        final KnowledgeController it = await reader();
        unawaited(it.meaningModel.fetch());
        await _settle();
        unawaited(it.add('/mnt/photos'));
        await _settle();
        core.done(_dir);
        await _settle();
        expect(index.calls.skip(1), <String>[
          'add /mnt/photos',
          'look 2',
          'stop',
        ]);
        return it;
      }

      test('has it counted anew', () async {
        await counting();
        await index.end(state: KnowledgeJobState.stopped);
        await _settle();
        expect(index.calls.skip(4), <String>[_openOwn, 'look 2']);
      });

      test('leaves it alone if the person ended that', () async {
        final KnowledgeController it = await counting();
        await it.stop();
        await index.end(state: KnowledgeJobState.stopped);
        await _settle();
        expect(index.calls.skip(5), <String>[_openOwn, 'understand']);
      });
    });

    test('that ends while new files are looked for keeps the answer', () async {
      final KnowledgeController it = await reader();
      unawaited(it.meaningModel.fetch());
      await _settle();
      unawaited(it.lookAgain(1));
      await _settle();
      core.done(_dir);
      await _settle();
      await index.end(state: KnowledgeJobState.stopped);
      await _settle();
      expect(it.unchanged, isNull);
      await index.end();
      await _settle();
      expect(it.unchanged, 1);
    });

    test('that comes to its end in that moment is kept, unused', () async {
      final KnowledgeController it = await reader();
      final Future<void> fetched = it.meaningModel.fetch();
      core.done(_dir);
      await it.setMeaning(on: false);
      await fetched;
      expect(it.meaningStep, ModelStep.off);
      expect(it.meaningModel.isHere, isTrue);
      expect(index.calls, <String>['open']);
    });

    test('is cut by the end of the app, and wished for at the next', () async {
      final KnowledgeController it = await reader(
        patience: const Duration(minutes: 1),
      );
      unawaited(it.meaningModel.fetch());
      await _settle();
      await it.close();
      expect(core.log.last, 'cancel');
      expect(remembered(), insideModel(meaningEntry));

      index = _Index();
      final KnowledgeController next = await reader();
      expect(next.meaningStep, ModelStep.offered);
      expect(next.meaningModel.isMissing, isTrue);
      expect(index.calls, <String>['open'], reason: 'the questions go on');
    });

    test('has the app wait until the core deleted what it had', () async {
      core.lingers = true;
      final KnowledgeController it = await reader(
        patience: const Duration(minutes: 1),
      );
      unawaited(it.meaningModel.fetch());
      await _settle();
      bool closed = false;
      unawaited(it.close().then((_) => closed = true));
      await _settle();
      expect((core.log.last, closed), ('cancel', false));
      core.fail(TextModelFailureKind.cancelled);
      await _settle();
      expect(closed, isTrue);
    });

    test('over a dead connection holds no window open', () async {
      core.lingers = true;
      final KnowledgeController it = await reader(
        patience: const Duration(minutes: 1),
      );
      unawaited(it.meaningModel.fetch());
      await _settle();
      await it.close().timeout(const Duration(seconds: 5));
      expect(core.log.last, 'cancel');
    });

    test('is cut also where no folder was opened yet', () async {
      core.lingers = true;
      index.begun = false;
      final KnowledgeController it = await reader(
        patience: const Duration(minutes: 1),
      );
      unawaited(it.meaningModel.fetch());
      await _settle();
      bool closed = false;
      unawaited(it.close().then((_) => closed = true));
      await _settle();
      expect((core.log.last, closed), ('cancel', false));
      core.fail(TextModelFailureKind.cancelled);
      await _settle();
      expect(closed, isTrue);
      expect(index.calls, isEmpty);
    });

    test('is unpacked before the app ends once all of it is here', () async {
      final KnowledgeController it = await reader(
        patience: const Duration(seconds: 12),
      );
      unawaited(it.meaningModel.fetch());
      core.progress(meaningBytes);
      await _settle();
      bool closed = false;
      unawaited(it.close().then((_) => closed = true));
      await Future<void>.delayed(const Duration(milliseconds: 1200));
      expect((core.log.length, closed), (1, false));
      core.done(_dir);
      await _settle();
      expect(closed, isTrue);
      expect(remembered(), insideModel(meaningEntry));
    });
  });

  group('who changes the mind while the index is opened anew', () {
    test('gets what was chosen last', () async {
      core.installed[meaningEntry.file] = _dir;
      final KnowledgeController it = await reader();
      index.openWaits = Completer<void>();
      final Future<Object?> on = it.setMeaning(on: true);
      await _settle();
      await it.setMeaning(on: false);
      index.openWaits!.complete();
      await on;
      expect(index.calls, <String>['open', _openOwn, 'open']);
      expect(index.meaningNow.state, KnowledgeMeaningState.off);
      expect(index.running, isNull);
    });
  });

  group('a model that does not start', () {
    setUp(() {
      wished();
      core.installed[meaningEntry.file] = _dir;
      index.refuses['open'] = refusal(KnowledgeFailureKind.model);
    });

    test('keeps nobody from the files', () async {
      final KnowledgeController it = await reader();
      expect(index.calls, <String>[_openOwn, 'open']);
      expect((it.failure, it.canAsk), (null, true));
      expect(it.meaningFailure?.kind, KnowledgeFailureKind.model);
      expect((it.withoutModel, it.meaningStep), (true, ModelStep.used));
    });

    test('is tried again on request', () async {
      final KnowledgeController it = await reader();
      await it.goOn();
      expect(index.calls.skip(2), <String>[_openOwn, 'understand']);
      expect((it.meaningFailure, it.withoutModel), (null, false));
    });

    test('stays the reason when something else is asked for', () async {
      final KnowledgeController it = await reader();
      await it.approve(1, skip: const <String>[], apart: const <String>[]);
      expect(it.meaningFailure?.kind, KnowledgeFailureKind.model);
    });

    test('is deleted and fetched anew on request', () async {
      final KnowledgeController it = await reader();
      await it.renewMeaning();
      expect(core.log, <String>['download ${meaningEntry.name}']);
      core.done(_dir);
      await _settle();
      expect(index.calls.skip(2), <String>['open', _openOwn, 'understand']);
      expect((it.meaningFailure, it.meaningStep), (null, ModelStep.used));
    });

    test('is not blamed for an index that does not open at all', () async {
      final _Closed closed = _Closed();
      index = closed;
      final KnowledgeController it = await reader();
      expect(it.failure?.kind, KnowledgeFailureKind.indexBusy);
      expect(it.meaningFailure, isNull);
      closed.shut = false;
      await it.goOn();
      expect(it.failure, isNull);
      expect(index.calls, <String>[_openOwn, 'understand']);
    });

    test('nor for one that does not open again without it', () async {
      kept.saved = null;
      final _Closed closed = _Closed()..shut = false;
      index = closed;
      final KnowledgeController it = await reader();
      closed.shut = true;
      await it.setMeaning(on: true);
      expect(it.failure?.kind, KnowledgeFailureKind.indexBusy);
      await it.setMeaning(on: false);
      closed.shut = false;
      await it.goOn();
      expect(index.calls, <String>['open', 'open']);
    });
  });

  group('a model that does not load for a question', () {
    KnowledgeFailure because(TextFailureKind why) =>
        KnowledgeFailure(kind: KnowledgeFailureKind.model, text: why);

    test('is a reason to fetch it anew, a slow one is none', () async {
      wished();
      core.installed[meaningEntry.file] = _dir;
      final KnowledgeController it = await reader();
      it.searched(null);
      it.searched(because(TextFailureKind.endpointTimedOut));
      expect(it.meaningFailure, isNull);
      it.searched(because(TextFailureKind.modelLoadFailed));
      expect(it.meaningFailure?.kind, KnowledgeFailureKind.model);
      await it.goOn();
      expect(it.meaningFailure, isNull);
    });

    test('is none any more once a question found by meaning', () async {
      wished();
      core.installed[meaningEntry.file] = _dir;
      final KnowledgeController it = await reader();
      it
        ..searched(because(TextFailureKind.modelLoadFailed))
        ..searched(null);
      expect(it.meaningFailure, isNotNull, reason: 'the preparing still waits');
      index.meaningNow = const KnowledgeMeaning(
        state: KnowledgeMeaningState.ready,
        passages: 10,
        understood: 10,
        failed: 0,
      );
      await it.show();
      it.searched(null);
      expect(it.meaningFailure, isNull);
      it.searched(because(TextFailureKind.endpointTimedOut));
      expect(it.meaningFailure, isNull, reason: 'slow is not damaged');
    });

    test('is none for a switch that is off, nor for Ollama', () async {
      core.installed[meaningEntry.file] = _dir;
      final KnowledgeController off = await reader()
        ..searched(because(TextFailureKind.modelLoadFailed));
      expect(off.meaningFailure, isNull);
      kept.saved = const KnowledgeMemory(meaning: _ollamas).encode();
      final KnowledgeController other = await reader()
        ..searched(because(TextFailureKind.modelLoadFailed));
      expect(other.meaningFailure, isNull);
    });
  });

  group('off', () {
    test('stops the preparing at once and keeps the model', () async {
      wished();
      core.installed[meaningEntry.file] = _dir;
      final KnowledgeController it = await reader();
      expect(index.running, KnowledgeJobKind.understand);
      final Future<Object?> off = it.setMeaning(on: false);
      await _settle();
      expect(index.calls.last, 'stop');
      expect(it.meaningStep, ModelStep.off);
      await index.end(state: KnowledgeJobState.stopped);
      await off;
      expect(index.calls.last, 'open');
      expect(it.meaningModel.isHere, isTrue);
    });

    test('lets the model be deleted, and says when it stays', () async {
      final Directory own = Directory.systemTemp.createTempSync('meaning');
      addTearDown(() => own.deleteSync(recursive: true));
      final Directory model = Directory('${own.path}/m')..createSync();
      final File inTheWay = File('${model.path}.old')..createSync();
      core.installed[meaningEntry.file] = model.path;
      final KnowledgeController it = await reader();
      expect(await it.meaningModel.erase(), isFalse);
      expect((it.meaningModel.stays, it.meaningModel.isHere), (true, true));
      // The core lets go of its files a moment after the index is closed.
      Timer(const Duration(milliseconds: 100), inTheWay.deleteSync);
      expect(await it.meaningModel.erase(), isTrue);
      expect((it.meaningModel.stays, it.meaningModel.isHere), (false, false));
      expect(own.listSync(), isEmpty);
    });
  });

  test('a model that is wanted again is not deleted', () async {
    final Directory own = Directory.systemTemp.createTempSync('meaning');
    addTearDown(() => own.deleteSync(recursive: true));
    final Directory model = Directory('${own.path}/m')..createSync();
    final File inTheWay = File('${model.path}.old')..createSync();
    core.installed[meaningEntry.file] = model.path;
    final KnowledgeController it = await reader();
    final Future<bool> erased = it.meaningModel.erase();
    await it.setMeaning(on: true);
    inTheWay.deleteSync();
    expect(await erased, isFalse);
    expect((it.meaningModel.isHere, it.meaningModel.stays), (true, false));
    expect(model.existsSync(), isTrue);
  });

  group('who uses Ollama for it', () {
    setUp(() => kept.saved = const KnowledgeMemory(meaning: _ollamas).encode());

    test('keeps it until the switch goes off and on', () async {
      final KnowledgeController it = await reader();
      expect((it.meaningByOllama, it.meaningStep), (true, ModelStep.used));
      expect(index.calls, <String>['open bge-m3:latest', 'understand']);
      expect(core.log, isEmpty);
      final Future<Object?> off = it.setMeaning(on: false);
      await _settle();
      await index.end(state: KnowledgeJobState.stopped);
      await off;
      await it.setMeaning(on: true);
      expect(it.meaningByOllama, isFalse);
      expect(it.meaningStep, ModelStep.offered);
    });

    test('keeps it also in a build without a model', () async {
      core.meaning = const <TextModelEntry>[];
      final KnowledgeController it = await reader();
      expect((it.meaningPossible, it.meaningByOllama), (true, true));
      expect(index.calls.first, 'open bge-m3:latest');
    });
  });

  test('a build without a model forgets the wish for one', () async {
    wished();
    core.meaning = const <TextModelEntry>[];
    final KnowledgeController it = await reader();
    expect((it.meaningStep, it.meaningPossible), (ModelStep.off, false));
    expect(index.calls, <String>['open']);
  });

  test('how long and how much is guessed from what was measured', () async {
    expect(preparingSeconds(37000), 3700);
    expect(scanSeconds(1000), 1300);
    // The archive, and 346 MB that come out of it.
    expect(
      (await reader()).meaningModel.roomNeeded,
      greaterThan(meaningBytes + 346387102),
    );
  });
}

/// An index that another program holds open.
class _Closed extends _Index {
  bool shut = true;

  @override
  Future<void> open({KnowledgeMeaningModel? meaning}) => shut
      ? throw refusal(KnowledgeFailureKind.indexBusy)
      : super.open(meaning: meaning);
}
