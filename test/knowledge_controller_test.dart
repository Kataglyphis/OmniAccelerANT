import 'dart:async';
import 'dart:ui' show AppExitResponse;

import 'package:flutter_test/flutter_test.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_boot.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_controller.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_memory.dart';
import 'package:omni_accelerant/src/rust/api/knowledge.dart';

import 'support/fake_knowledge.dart';

/// Lets every waiting step of the reader run.
Future<void> _settle() => pumpEventQueue(times: 50);

const KnowledgeMeaningModel _bge = KnowledgeMeaningModel(
  baseUrl: 'http://127.0.0.1:11434',
  model: 'bge-m3:latest',
);

void main() {
  late FakeKnowledge index;
  late FakeTextStore kept;

  KnowledgeController reader({
    Duration patience = const Duration(milliseconds: 50),
    Duration tryAgainAfter = const Duration(minutes: 3),
  }) => KnowledgeController(
    client: index,
    memory: KnowledgeMemoryStore(kept),
    exitPatience: patience,
    tryAgainAfter: tryAgainAfter,
    now: () => DateTime(2026, 12, 30, 12),
  );

  setUp(() {
    index = FakeKnowledge();
    kept = FakeTextStore();
  });

  group('the start of the app', () {
    test('makes no index when no folder was ever chosen', () async {
      final KnowledgeController it = reader();
      await it.resume();
      expect(index.calls, isEmpty);
      expect(it.known, isTrue);
      expect(it.sources, isEmpty);
    });

    test('goes on reading where the last run ended', () async {
      index = FakeKnowledge(
        begun: true,
        holds: <KnowledgeSource>[readFolder(waiting: 20)],
      );
      final KnowledgeController it = reader();
      await it.resume();
      expect(index.calls, <String>['open', 'read']);
      expect(it.canAsk, isTrue);
    });

    test('reads nothing that a person ended, and nothing unapproved', () async {
      kept.saved = '{"stopped":true}';
      index = FakeKnowledge(
        begun: true,
        holds: <KnowledgeSource>[readFolder(waiting: 20)],
      );
      final KnowledgeController it = reader();
      await it.resume();
      expect(index.calls, <String>['open']);
      expect(it.stopped, isTrue);

      kept.saved = null;
      index = FakeKnowledge(begun: true, holds: <KnowledgeSource>[folder()]);
      await reader().resume();
      expect(index.calls, <String>['open']);
    });

    test(
      'looks for new files once a day, and for a count that was cut',
      () async {
        index = FakeKnowledge(
          begun: true,
          holds: <KnowledgeSource>[
            readFolder(lookedAt: DateTime(2026, 12, 29, 11)),
            readFolder(id: 2, lookedAt: DateTime(2026, 12, 29, 13)),
            folder(id: 3, looked: false),
          ],
        );
        await reader().resume();
        await index.end();
        await _settle();
        await index.end();
        await _settle();
        expect(index.calls, <String>['open', 'look 1', 'look 3']);
      },
    );

    test('a refusal to open is kept, and trying again opens anew', () async {
      index = FakeKnowledge(
        begun: true,
        holds: <KnowledgeSource>[readFolder(waiting: 1)],
      );
      index.refuses['open'] = refusal(KnowledgeFailureKind.diskFull);
      final KnowledgeController it = reader();
      await it.show();
      expect(it.failure?.kind, KnowledgeFailureKind.diskFull);
      expect(it.sources, isEmpty);
      await it.goOn();
      expect(it.failure, isNull);
      expect(index.calls, <String>['open', 'open', 'read']);
    });
  });

  group('a new folder', () {
    test('is counted, and read only after the person said so', () async {
      final KnowledgeController it = reader();
      expect(await it.add('/home/me/Papers'), isNull);
      expect(index.calls, <String>['open', 'add /home/me/Papers', 'look 1']);
      await index.end(holds: <KnowledgeSource>[folder()]);
      await _settle();
      expect(index.running, isNull);
      expect(it.canAsk, isFalse);

      await it.approve(1, skip: <String>['old'], apart: <String>['manuals']);
      expect(index.calls.skip(3), <String>[
        'approve 1 skip [old] apart [manuals]',
        'read',
      ]);
      index.tell(handled: 1, total: 120);
      await _settle();
      expect(it.canAsk, isTrue);
    });

    test('that is called like another gets a number', () async {
      final KnowledgeController it = reader();
      await it.add('/home/me/Papers');
      await index.end();
      await _settle();
      index.refuses['add'] = refusal(KnowledgeFailureKind.nameTaken);
      expect(await it.add('/mnt/usb/Papers'), isNull);
      expect(index.calls, contains('add /mnt/usb/Papers as Papers 2'));
    });

    test('makes a long reading wait, a paused one too', () async {
      index = FakeKnowledge(
        begun: true,
        holds: <KnowledgeSource>[readFolder(waiting: 20)],
      );
      final KnowledgeController it = reader();
      await it.resume();
      it.pause(paused: true);
      await it.add('/mnt/usb/Photos');
      expect(index.calls, <String>[
        'open',
        'read',
        'pause',
        'add /mnt/usb/Photos',
        'stop',
      ]);
      await index.end(state: KnowledgeJobState.stopped);
      await _settle();
      expect(index.running, KnowledgeJobKind.look);
      expect(it.stopped, isFalse, reason: 'the person did not end the reading');
      await index.end();
      await _settle();
      expect(index.running, KnowledgeJobKind.read);
      expect(index.calls.last, 'pause');
    });

    test('that is refused leaves the reason to its field', () async {
      final KnowledgeController it = reader();
      index.refuses['add'] = refusal(KnowledgeFailureKind.folderMissing);
      final KnowledgeFailure? why = await it.add('/nowhere');
      expect(why?.kind, KnowledgeFailureKind.folderMissing);
      expect(it.adding, (root: '/nowhere', refusal: why));
      expect(it.failure, isNull);
    });

    test(
      'that lies in another one is no riddle once that one is gone',
      () async {
        index = FakeKnowledge(
          begun: true,
          holds: <KnowledgeSource>[readFolder()],
        );
        final KnowledgeController it = reader();
        await it.resume();
        index.refuses['add'] = refusal(
          KnowledgeFailureKind.sourceOverlaps,
          source: 1,
        );
        await it.add('/home/me/Papers/old');
        expect(it.adding?.refusal?.source, 1);
        await it.remove(1);
        expect(it.adding, isNull, reason: 'the sentence would name nobody');
      },
    );
  });

  group('a folder that is removed', () {
    test('is erased before the eyes of the person', () async {
      index = FakeKnowledge(
        begun: true,
        holds: <KnowledgeSource>[readFolder()],
      );
      final KnowledgeController it = reader();
      await it.resume();
      await it.remove(1);
      await _settle();
      expect(it.running?.job, KnowledgeJobKind.tidy);
      await index.end();
      await _settle();
      expect((it.running, it.working, it.failure), (null, false, null));
    });

    test('lets no reading wait until it is erased', () async {
      index = FakeKnowledge(
        begun: true,
        holds: <KnowledgeSource>[readFolder(), folder(id: 2)],
      );
      final KnowledgeController it = reader();
      await it.resume();
      await it.remove(1);
      await it.approve(2, skip: <String>[], apart: <String>[]);
      await _settle();
      expect(index.calls.last, 'stop');
      await index.end(state: KnowledgeJobState.stopped);
      await _settle();
      expect(index.running, KnowledgeJobKind.read);
      expect(it.stopped, isFalse, reason: 'the person ended nothing');
    });
  });

  group('the preparing for the search by meaning, which takes hours', () {
    late KnowledgeController it;
    setUp(() async {
      kept.saved = const KnowledgeMemory(meaning: _bge).encode();
      index = FakeKnowledge(
        begun: true,
        holds: <KnowledgeSource>[readFolder(), folder(id: 2)],
      );
      it = reader();
      await it.resume();
      await _settle();
      expect(it.running?.job, KnowledgeJobKind.understand);
    });

    test('makes room for a folder that is approved, and goes on', () async {
      await it.approve(2, skip: <String>[], apart: <String>[]);
      await _settle();
      expect(index.calls.where((String call) => call == 'stop'), hasLength(1));
      await index.end(state: KnowledgeJobState.stopped);
      await _settle();
      expect(index.running, KnowledgeJobKind.read);
      expect(it.stopped, isFalse, reason: 'the person ended nothing');
      await index.end(
        holds: <KnowledgeSource>[readFolder(), readFolder(id: 2)],
      );
      await _settle();
      expect(index.running, KnowledgeJobKind.understand);
    });

    test('begins anew without a folder that is removed', () async {
      await it.remove(1);
      expect(index.calls.last, 'stop', reason: 'the core erases first');
      await index.end(state: KnowledgeJobState.stopped);
      await _settle();
      expect(index.running, KnowledgeJobKind.understand);
      expect((it.stopped, it.failure, it.meaningFailure), (false, null, null));
    });
  });

  group('a job that ends', () {
    test('a reading is told to be over until the next one begins', () async {
      index = FakeKnowledge(
        begun: true,
        holds: <KnowledgeSource>[readFolder(waiting: 20)],
      );
      final KnowledgeController it = reader();
      await it.resume();
      expect(it.readDone, isFalse);
      await index.end(state: KnowledgeJobState.stopped);
      await _settle();
      expect(it.readDone, isFalse, reason: 'it did not come to its end');
      await it.goOn();
      await index.end(leftWaiting: 20);
      await _settle();
      expect(it.readDone, isTrue);
      await it.goOn();
      await index.end();
      await _settle();
      expect(index.running, KnowledgeJobKind.read);
      expect(it.readDone, isFalse);
    });

    test('what is approved during a reading is read after it', () async {
      index = FakeKnowledge(
        begun: true,
        holds: <KnowledgeSource>[readFolder(waiting: 20), folder(id: 2)],
      );
      final KnowledgeController it = reader();
      await it.resume();
      await it.approve(2, skip: <String>[], apart: <String>[]);
      await index.end(
        holds: <KnowledgeSource>[
          readFolder(),
          readFolder(id: 2, read: 0, waiting: 120),
        ],
      );
      await _settle();
      expect(index.calls.where((call) => call == 'read'), hasLength(2));
    });

    test('files that stay unread start no endless reading', () async {
      index = FakeKnowledge(
        begun: true,
        holds: <KnowledgeSource>[readFolder(waiting: 3)],
      );
      final KnowledgeController it = reader(tryAgainAfter: Duration.zero);
      await it.resume();
      await index.end(leftWaiting: 3);
      await _settle();
      expect(index.calls.skip(2), <String>['look 1']);
      await index.end();
      await _settle();
      expect(index.calls.skip(3), <String>['read']);
      await index.end(leftWaiting: 3);
      await _settle();
      expect(index.running, isNull, reason: 'the second try read nothing');
      expect((it.leftAlone, it.triesAgain), (3, false));
      await it.goOn();
      expect(index.calls.skip(4), <String>['look 1']);
    });

    test('files that were too new are read a little later', () async {
      index = FakeKnowledge(
        begun: true,
        holds: <KnowledgeSource>[readFolder(waiting: 3)],
      );
      final KnowledgeController it = reader(tryAgainAfter: Duration.zero);
      await it.resume();
      await index.end(leftWaiting: 3);
      await _settle();
      await index.end();
      await _settle();
      await index.end(
        leftWaiting: 1,
        holds: <KnowledgeSource>[readFolder(waiting: 1)],
      );
      await _settle();
      expect(index.running, KnowledgeJobKind.look, reason: 'it helped, so on');
    });

    test('nothing is tried again after a person ended the reading', () async {
      index = FakeKnowledge(
        begun: true,
        holds: <KnowledgeSource>[readFolder(waiting: 3)],
      );
      final KnowledgeController it = reader();
      await it.resume();
      await index.end(leftWaiting: 3);
      await _settle();
      expect(it.triesAgain, isTrue);
      await it.stop();
      expect(it.triesAgain, isFalse);
    });

    test(
      'a folder that is away is no failure, and a later look finds it',
      () async {
        index = FakeKnowledge(
          begun: true,
          holds: <KnowledgeSource>[readFolder()],
        );
        final KnowledgeController it = reader();
        await it.resume();
        await it.lookAgain(1);
        await index.end(
          state: KnowledgeJobState.failed,
          failure: refusal(KnowledgeFailureKind.folderMissing),
        );
        await _settle();
        expect(it.away, <int>{1});
        expect(it.failure, isNull);
        await it.lookAgain(1);
        await index.end();
        await _settle();
        expect(it.away, isEmpty);
      },
    );

    test('a folder that a reading misses is away until it is back', () async {
      index = FakeKnowledge(
        begun: true,
        holds: <KnowledgeSource>[readFolder(waiting: 20)],
      );
      final KnowledgeController it = reader();
      await it.resume();
      index.tell(state: KnowledgeJobState.folderMissing, missing: <int>[1]);
      await _settle();
      expect(it.away, <int>{1});
      index.tell(handled: 3, total: 20);
      await _settle();
      expect(it.away, isEmpty);
    });

    for (final bool atOnce in <bool>[false, true]) {
      test('a folder that a count missed and the reading finds is counted '
          "after all, ${atOnce ? 'at its end' : 'while it reads'}", () async {
        index = FakeKnowledge(
          begun: true,
          holds: <KnowledgeSource>[
            readFolder(waiting: 20, lookedAt: DateTime(2026, 12, 20)),
          ],
        );
        final KnowledgeController it = reader();
        await it.resume();
        await index.end(
          state: KnowledgeJobState.failed,
          failure: refusal(KnowledgeFailureKind.folderMissing, source: 1),
        );
        await _settle();
        expect(index.running, KnowledgeJobKind.read);
        index.tell(state: KnowledgeJobState.folderMissing, missing: <int>[1]);
        await _settle();
        expect(it.away, <int>{1});
        if (!atOnce) {
          index.tell(handled: 3, total: 20);
          await _settle();
          expect(it.away, isEmpty);
        }
        await index.end();
        await _settle();
        expect(it.away, isEmpty);
        expect(index.running, KnowledgeJobKind.look);
      });
    }

    test(
      'a folder that changed while it was counted is counted anew',
      () async {
        final KnowledgeController it = reader();
        await it.add('/home/me/Papers');
        await index.end(
          state: KnowledgeJobState.failed,
          failure: refusal(KnowledgeFailureKind.sourceChanged),
        );
        await _settle();
        expect(index.calls.where((call) => call == 'look 1'), hasLength(2));
        await it.remove(1);
        await index.end(
          state: KnowledgeJobState.failed,
          failure: refusal(KnowledgeFailureKind.sourceChanged),
        );
        await _settle();
        expect(index.calls.where((call) => call == 'look 1'), hasLength(2));
        expect(it.failure, isNull);
      },
    );

    test('a fault is told without its words, which may hold a path', () async {
      index = _Faulty();
      final KnowledgeController it = reader();
      await it.resume();
      expect(it.failure?.kind, KnowledgeFailureKind.internal);
      expect(it.known, isTrue);
    });

    test('a failure of the reading is told, and going on clears it', () async {
      index = FakeKnowledge(
        begun: true,
        holds: <KnowledgeSource>[readFolder(waiting: 20)],
      );
      final KnowledgeController it = reader();
      await it.resume();
      await index.end(
        state: KnowledgeJobState.failed,
        failure: refusal(KnowledgeFailureKind.diskFull),
      );
      await _settle();
      expect(it.failure?.kind, KnowledgeFailureKind.diskFull);
      expect(index.running, isNull);
      await it.goOn();
      expect(it.failure, isNull);
      expect(index.running, KnowledgeJobKind.read);
    });

    test("another start's job is watched, and ours comes after it", () async {
      index = FakeKnowledge(
        begun: true,
        holds: <KnowledgeSource>[readFolder(waiting: 20)],
      );
      await index.understand();
      final KnowledgeController it = reader();
      await it.resume();
      expect(it.job?.job ?? index.running, KnowledgeJobKind.understand);
      expect(it.failure, isNull);
      await index.end();
      await _settle();
      expect(index.running, KnowledgeJobKind.read);
    });
  });

  group('a person who asks for new files', () {
    late KnowledgeController it;
    setUp(() async {
      index = FakeKnowledge(
        begun: true,
        holds: <KnowledgeSource>[
          readFolder(),
          readFolder(id: 2, name: 'Bills'),
        ],
      );
      it = reader();
      await it.resume();
    });

    Future<int?> finds(
      KnowledgeSource source, {
      KnowledgeJobState state = KnowledgeJobState.done,
      bool acceptMissing = false,
    }) async {
      await it.lookAgain(1, acceptMissing: acceptMissing);
      expect(
        it.unchanged,
        isNull,
        reason: 'the last word is no answer to this',
      );
      await index.end(
        state: state,
        holds: <KnowledgeSource>[
          source,
          readFolder(id: 2, name: 'Bills'),
        ],
      );
      await _settle();
      return it.unchanged;
    }

    test('hears that there are none, until the next wish', () async {
      expect(await finds(readFolder()), 1);
      it.forgetUnchanged();
      expect(it.unchanged, isNull);
      expect(await finds(readFolder()), 1);
      await it.rename(2, 'Old bills');
      expect(it.unchanged, isNull);
    });

    test('hears nothing of it where something else is told', () async {
      expect(await finds(readFolder(), state: KnowledgeJobState.stopped), null);
      expect(await finds(readFolder(), acceptMissing: true), null);
      const KnowledgeDoubt gone = KnowledgeDoubt(
        kind: KnowledgeDoubtKind.manyMissing,
        missing: 8,
        known: 10,
      );
      expect(await finds(readFolder(doubt: gone)), null);
      expect(await finds(folder()), null, reason: 'its count asks for more');
      expect(await finds(readFolder(waiting: 3)), null);
      expect(index.running, KnowledgeJobKind.read);
    });

    test('is told nothing by a count of the app itself', () async {
      index = FakeKnowledge(
        begun: true,
        holds: <KnowledgeSource>[readFolder(lookedAt: DateTime(2026, 12, 1))],
      );
      it = reader();
      await it.resume();
      expect(index.running, KnowledgeJobKind.look);
      await index.end();
      await _settle();
      expect(it.unchanged, isNull);
    });
  });

  group('the person', () {
    test('ends the reading for good, and begins it again', () async {
      index = FakeKnowledge(
        begun: true,
        holds: <KnowledgeSource>[readFolder(waiting: 20)],
      );
      final KnowledgeController it = reader();
      await it.resume();
      await it.stop();
      await index.end(state: KnowledgeJobState.stopped);
      await _settle();
      expect(index.running, isNull);
      expect(KnowledgeMemory.decode(kept.saved!).stopped, isTrue);
      await it.goOn();
      expect(index.running, KnowledgeJobKind.read);
      expect(KnowledgeMemory.decode(kept.saved!).stopped, isFalse);
    });

    test('ends a count without ending the reading', () async {
      final KnowledgeController it = reader();
      await it.add('/home/me/Papers');
      await _settle();
      await it.stop();
      await index.end(state: KnowledgeJobState.stopped);
      await _settle();
      expect(it.stopped, isFalse);
      expect(index.calls.last, 'stop');
    });

    test(
      'hears a refusal of a new name without a notice on the page',
      () async {
        index = FakeKnowledge(
          begun: true,
          holds: <KnowledgeSource>[readFolder()],
        );
        final KnowledgeController it = reader();
        await it.resume();
        index.refuses['rename'] = refusal(KnowledgeFailureKind.nameTaken);
        expect(
          (await it.rename(1, 'Bills'))?.kind,
          KnowledgeFailureKind.nameTaken,
        );
        expect(it.failure, isNull);
      },
    );
  });

  group('the search by meaning', () {
    test('is turned on after the job in between, and prepared', () async {
      index = FakeKnowledge(
        begun: true,
        holds: <KnowledgeSource>[readFolder(waiting: 20)],
      )..offered = _bge;
      final KnowledgeController it = reader();
      await it.show();
      expect(it.offer, _bge);
      expect(it.meaningOn, isFalse);
      final Future<KnowledgeFailure?> turned = it.setMeaning(on: true);
      await _settle();
      expect(index.calls.last, 'stop', reason: 'the index is still in use');
      await index.end(state: KnowledgeJobState.stopped);
      await turned;
      expect(index.calls.skip(3), <String>['open bge-m3:latest', 'read']);
      await index.end(holds: <KnowledgeSource>[readFolder()]);
      await _settle();
      expect(index.running, KnowledgeJobKind.understand);
      expect(KnowledgeMemory.decode(kept.saved!).meaning, _bge);
    });

    test('starts over when another model prepared it', () async {
      kept.saved = const KnowledgeMemory(meaning: _bge).encode();
      index = _OtherModel(<KnowledgeSource>[readFolder()]);
      await reader().resume();
      expect(index.calls, <String>['open bge-m3:latest', 'understand again']);
    });

    test('a failure of its model is no failure of the reading', () async {
      kept.saved = const KnowledgeMemory(meaning: _bge).encode();
      index = FakeKnowledge(
        begun: true,
        holds: <KnowledgeSource>[readFolder()],
      );
      final KnowledgeController it = reader();
      await it.resume();
      await index.end(
        state: KnowledgeJobState.failed,
        failure: refusal(KnowledgeFailureKind.meaningFails),
      );
      await _settle();
      expect(it.meaningFailure?.kind, KnowledgeFailureKind.meaningFails);
      expect(it.failure, isNull);
      expect(index.running, isNull, reason: 'it is not tried for ever');
    });
  });

  group('the end of the app', () {
    test(
      'waits for the files that are open, and starts nothing more',
      () async {
        index = FakeKnowledge(
          begun: true,
          holds: <KnowledgeSource>[readFolder(waiting: 20)],
        );
        final KnowledgeController it = reader(
          patience: const Duration(minutes: 1),
        );
        await it.resume();
        bool closed = false;
        unawaited(it.close().then((_) => closed = true));
        await _settle();
        expect(index.calls, <String>['open', 'read', 'askStop', 'stop']);
        expect(closed, isFalse);
        await index.end(state: KnowledgeJobState.stopped);
        await _settle();
        expect(closed, isTrue);
        expect(index.running, isNull);
        expect(kept.saved, isNull, reason: 'the next start reads on');
      },
    );

    test('does not wait for ever for a file that hangs', () async {
      index = FakeKnowledge(
        begun: true,
        holds: <KnowledgeSource>[readFolder(waiting: 20)],
      );
      final KnowledgeController it = reader();
      await it.resume();
      await it.close();
    });

    testWidgets('the system asks, and the app says yes once it is done', (
      tester,
    ) async {
      index = FakeKnowledge(
        begun: true,
        holds: <KnowledgeSource>[readFolder(waiting: 20)],
      );
      final KnowledgeController it = reader(
        patience: const Duration(minutes: 1),
      );
      final listener = keepReading(it);
      addTearDown(listener.dispose);
      await tester.pump();
      expect(index.running, KnowledgeJobKind.read);
      AppExitResponse? answered;
      unawaited(
        tester.binding.handleRequestAppExit().then((r) => answered = r),
      );
      await tester.pump();
      expect(answered, isNull);
      await index.end(state: KnowledgeJobState.stopped);
      await tester.pump();
      expect(answered, AppExitResponse.exit);
    });
  });
}

class _Faulty extends FakeKnowledge {
  _Faulty() : super(begun: true);

  @override
  Future<List<KnowledgeSource>> sources() =>
      throw StateError('/home/me/Papers/flat.txt');
}

/// An index that another model understood.
class _OtherModel extends FakeKnowledge {
  _OtherModel(List<KnowledgeSource> holds) : super(begun: true, holds: holds);

  @override
  Future<KnowledgeMeaning> meaning() async => const KnowledgeMeaning(
    state: KnowledgeMeaningState.otherModel,
    model: 'nomic-embed-text',
    passages: 10,
    understood: 10,
    failed: 0,
  );
}
