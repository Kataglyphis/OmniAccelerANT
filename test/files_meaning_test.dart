// The page of the search by meaning: from its switch over the download to the prepared files, and every way it fails.
@TestOn('vm')
library;

import 'dart:io';

import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/files/files_words.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/files/meaning_section.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/native_model_panel.dart'
    show describeModelFailure;
import 'package:omni_accelerant/Pages/AiPlaygroundPage/native_model_store.dart';
import 'package:omni_accelerant/l10n/app_localizations_en.dart';
import 'package:omni_accelerant/src/rust/api/knowledge.dart';
import 'package:omni_accelerant/src/rust/api/text.dart' show TextFailureKind;
import 'package:omni_accelerant/src/rust/api/text_models.dart';
import 'package:omni_accelerant/src/rust/frb_generated.dart';
import 'package:url_launcher/link.dart';

import 'support/fake_knowledge.dart';
import 'support/fake_models.dart';
import 'support/files_page.dart';
import 'support/meaning_states.dart';

final AppLocalizationsEn _en = AppLocalizationsEn();
final Finder _toggle = find.byKey(const ValueKey<String>('filesMeaning'));
final Finder _download = find.byKey(
  const ValueKey<String>('filesMeaningDownload'),
);
final Finder _cancel = find.byKey(const ValueKey<String>('filesMeaningCancel'));

FakeKnowledge _read({int waiting = 0}) => FakeKnowledge(
  begun: true,
  holds: <KnowledgeSource>[readFolder(waiting: waiting)],
);

/// Whether the keyboard is on [what] or in it.
bool _focused(Finder what) {
  final BuildContext? now = FocusManager.instance.primaryFocus?.context;
  return now != null &&
      find
          .descendant(
            of: what,
            matching: find.byElementPredicate((Element e) => e == now),
            matchRoot: true,
          )
          .evaluate()
          .isNotEmpty;
}

Future<void> _tabTo(WidgetTester tester, Finder what) async {
  for (int i = 0; i < 60 && !_focused(what); i++) {
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
  }
  expect(_focused(what), isTrue);
}

void main() {
  final FakeModels core = FakeModels();
  setUpAll(() => RustLib.initMock(api: core));
  setUp(core.reset);

  bool isOn(WidgetTester tester) =>
      tester.widget<SwitchListTile>(_toggle).value;

  /// The page with the switch on and the download offered.
  Future<FilesPage> offered(WidgetTester tester, {FakeKnowledge? index}) async {
    final FilesPage page = FilesPage(
      tester,
      index ?? _read(),
      meaning: meaningStore(),
    );
    await page.open();
    await page.tap(_toggle);
    return page;
  }

  testWidgets('the switch stands there without Ollama, and off', (
    tester,
  ) async {
    final FilesPage page = FilesPage(tester, _read(), meaning: meaningStore());
    await page.open();
    expect(isOn(tester), isFalse);
    expect(find.text(_en.filesMeaningWhat), findsOneWidget);
    expect(_download, findsNothing);
  });

  testWidgets('a build without a model says nothing of it', (tester) async {
    core.meaning = const <TextModelEntry>[];
    final FilesPage page = FilesPage(tester, _read(), meaning: meaningStore());
    await page.open();
    expect(_toggle, findsNothing);
  });

  testWidgets(
    'on, it says how big the model is, what it brings, how long that takes and whose it is',
    (tester) async {
      final FilesPage page = FilesPage(
        tester,
        MeaningIndex(meaningIs(KnowledgeMeaningState.off)),
        meaning: meaningStore(),
      );
      await page.open();
      await page.tap(_toggle);
      expect(isOn(tester), isTrue);
      expect(find.text(_en.filesMeaningNeeds('283\u00A0MB')), findsOneWidget);
      expect(
        find.text(_en.filesMeaningTime('about 60 minutes')),
        findsOneWidget,
      );
      expect(core.log, isEmpty, reason: 'nobody has agreed yet');
      expect(find.textContaining('comes from Google'), findsOneWidget);
      expect(find.text(_en.filesMeaningLicence), findsOneWidget);
      expect(
        tester
            .widget<Link>(
              find.descendant(
                of: find.byType(MeaningSection),
                matching: find.byType(Link),
              ),
            )
            .uri
            .toString(),
        'https://ai.google.dev/gemma/prohibited_use_policy',
      );
      await page.tapText(_en.dictationNotNow);
      expect((isOn(tester), _download.evaluate().length), (false, 0));
      expect(page.index.calls, <String>['open']);
    },
  );

  testWidgets('it guesses no time while files are still being read', (
    tester,
  ) async {
    await offered(tester, index: _read(waiting: 20));
    expect(find.text(_en.filesMeaningTimeLong), findsOneWidget);
    await offered(
      tester,
      index: MeaningIndex(meaningIs(KnowledgeMeaningState.off, passages: 0)),
    );
    expect(find.text(_en.filesMeaningTimeLong), findsOneWidget);
  });

  testWidgets('it names a disk that is too full before the download', (
    tester,
  ) async {
    final FilesPage page = await offered(
      tester,
      index: _read()..free = 500000000,
    );
    expect(
      find.text(_en.filesMeaningRoom('651\u00A0MB', '500\u00A0MB')),
      findsOneWidget,
    );
    await page.tapText(_en.filesTryAgain);
    expect(core.log, isEmpty);
    page.index.free = 5000000000;
    await page.tapText(_en.filesTryAgain);
    expect(core.log, <String>['download ${meaningEntry.name}']);
  });

  testWidgets('the download shows its figures, and the page may be left', (
    tester,
  ) async {
    final FilesPage page = await offered(tester);
    await page.tap(_download);
    core.progress(100000000);
    await page.settle();
    expect(
      find.text('Downloading and checking: 100 of 283 MB'),
      findsOneWidget,
    );
    expect(find.text(_en.filesMeaningComing), findsOneWidget);
    expect(page.reader.canAsk, isTrue);

    await tester.pumpWidget(const SizedBox());
    core.progress(meaningBytes);
    await page.settle();
    expect(core.log, <String>['download ${meaningEntry.name}']);

    final FilesPage again = FilesPage(tester, page.index, reader: page.reader);
    await again.open();
    expect(find.text(_en.aiModelUnpacking), findsOneWidget);
    core.done(meaningDir);
    await again.settle();
    expect(page.index.calls.skip(1), <String>[
      'open ${meaningEntry.name}',
      'understand',
    ]);
    page.index.tell(handled: 1200, total: 37000, secondsLeft: 2900);
    await again.settle();
    expect(find.textContaining('1,200 of 37,000 pieces'), findsOneWidget);
    expect(find.textContaining('about 48 minutes left'), findsOneWidget);
    expect(find.text(_en.filesMeaningMaking), findsOneWidget);
  });

  testWidgets('it can be cancelled, and is offered as before', (tester) async {
    final FilesPage page = await offered(tester);
    await page.tap(_download);
    await page.tap(_cancel);
    expect(core.log.last, 'cancel');
    expect((isOn(tester), _cancel.evaluate().length), (true, 0));
    expect(find.text(_en.filesMeaningNeeds('283\u00A0MB')), findsOneWidget);
    expect(find.text('Download'), findsOneWidget);
  });

  testWidgets('over a dead connection it says at once that it ends', (
    tester,
  ) async {
    core.lingers = true;
    final FilesPage page = await offered(tester);
    await page.tap(_download);
    await page.tap(_cancel);
    expect(find.text(_en.aiModelEnds), findsOneWidget);
    expect(find.text(_en.filesMeaningComing), findsNothing);
    core.fail(TextModelFailureKind.unreachable);
    await page.settle();
    expect(find.text(_en.aiModelEnds), findsNothing);
    expect(find.text(_en.aiModelFailedNetwork), findsNothing);
    expect(find.text('Download'), findsOneWidget);
  });

  testWidgets('cancelled while it is unpacked, it stays and nothing uses it', (
    tester,
  ) async {
    core.lingers = true;
    final FilesPage page = await offered(tester);
    await page.tap(_download);
    core.progress(meaningBytes);
    await page.settle();
    await page.tap(_cancel);
    core.done(meaningDir);
    await page.settle();
    expect(isOn(tester), isFalse);
    expect(find.text(_en.filesMeaningErase), findsOneWidget);
    expect(page.index.calls, <String>['open']);
  });

  testWidgets('it can be cancelled also after the last folder went', (
    tester,
  ) async {
    final FilesPage page = await offered(tester);
    await page.tap(_download);
    await page.reader.remove(1);
    await tester.runAsync(page.index.end);
    await page.settle();
    expect(page.reader.sources, isEmpty);
    await page.tap(_cancel);
    expect(core.log.last, 'cancel');
    expect(_toggle, findsNothing, reason: 'nothing is there to decide');
  });

  testWidgets('a model can be deleted also without a folder', (tester) async {
    core.installed[meaningEntry.file] = meaningDir;
    final FilesPage page = FilesPage(
      tester,
      FakeKnowledge(),
      meaning: meaningStore(),
    );
    await page.open();
    await page.tapText(_en.filesMeaningErase);
    expect(page.reader.meaningModel.isHere, isFalse);
    expect(_toggle, findsNothing);
  });

  testWidgets('it says that another download comes first', (tester) async {
    final NativeModelStore talking = NativeModelStore(root: () async => '/llm');
    addTearDown(talking.dispose);
    await talking.load();
    final Future<String?> other = talking.download(talkingEntry);
    final FilesPage page = await offered(tester);
    await page.tap(_download);
    expect(find.text(_en.aiModelWaits), findsOneWidget);
    core.done('/llm/smol');
    await other;
    await page.settle();
    expect(find.text(_en.aiModelWaits), findsNothing);
    expect(core.log.last, 'download ${meaningEntry.name}');
  });

  for (final TextModelFailureKind kind in TextModelFailureKind.values) {
    if (kind == TextModelFailureKind.cancelled) continue;
    testWidgets('a download that failed says why, and tries again: '
        '${kind.name}', (tester) async {
      final FilesPage page = await offered(tester);
      await page.tap(_download);
      core.fail(kind);
      await page.settle();
      expect(find.text(describeModelFailure(kind, _en)), findsOneWidget);
      expect(find.textContaining('why:'), findsNothing);
      expect(page.reader.canAsk, isTrue);
      await page.tapText(_en.filesTryAgain);
      expect(core.log.last, 'download ${meaningEntry.name}');
      core.done(meaningDir);
      await page.settle();
      expect(page.index.running, KnowledgeJobKind.understand);
    });
  }

  testWidgets('a panic of the core is a sentence too', (tester) async {
    final FilesPage page = await offered(tester);
    await page.tap(_download);
    core.breakOff();
    await page.settle();
    expect(find.text(_en.filesFailInternal), findsOneWidget);
    expect(find.textContaining('panic'), findsNothing);
    expect(find.text(_en.filesTryAgain), findsOneWidget);
  });

  testWidgets('a download that filled the disk says how much is missing', (
    tester,
  ) async {
    final FilesPage page = await offered(tester);
    await page.tap(_download);
    page.index.free = 100000000;
    // The core cannot tell a full disk from a broken archive while it unpacks.
    core.fail(TextModelFailureKind.archive);
    await page.settle();
    expect(
      find.text(_en.filesMeaningRoom('651\u00A0MB', '100\u00A0MB')),
      findsOneWidget,
    );
    expect(find.text(_en.aiModelFailedArchive), findsNothing);
  });

  testWidgets('a model that is gone since the last start is offered again', (
    tester,
  ) async {
    final FilesPage page = FilesPage(
      tester,
      _read(),
      kept: wishedMeaning(),
      meaning: meaningStore(),
    );
    await page.open();
    expect(isOn(tester), isTrue);
    expect(find.text(_en.filesMeaningAgain('283\u00A0MB')), findsOneWidget);
    expect(page.index.calls, <String>['open']);
  });

  testWidgets('a damaged model leaves the words, and is fetched anew', (
    tester,
  ) async {
    core.installed[meaningEntry.file] = meaningDir;
    final FilesPage page = FilesPage(
      tester,
      _read()..refuses['open'] = refusal(KnowledgeFailureKind.model),
      kept: wishedMeaning(),
      meaning: meaningStore(),
    );
    await page.open();
    expect(find.text(_en.filesMeaningBroken), findsOneWidget);
    expect(page.reader.canAsk, isTrue);
    await page.tapText(_en.filesMeaningRenew);
    expect(core.log, <String>['download ${meaningEntry.name}']);
    // The switch does not wait for that download.
    await page.tap(_toggle);
    expect((isOn(tester), core.log.last), (false, 'cancel'));
  });

  testWidgets('a model that fails at its work can be started again', (
    tester,
  ) async {
    core.installed[meaningEntry.file] = meaningDir;
    final FilesPage page = FilesPage(
      tester,
      _read(),
      kept: wishedMeaning(),
      meaning: meaningStore(),
    );
    await page.open();
    await tester.runAsync(
      () => page.index.end(
        state: KnowledgeJobState.failed,
        failure: refusal(KnowledgeFailureKind.meaningFails),
      ),
    );
    await page.settle();
    expect(find.text(_en.filesMeaningBroken), findsOneWidget);
    await page.tapText(_en.filesTryAgain);
    expect(page.index.calls.last, 'understand');
    expect(find.text(_en.filesMeaningBroken), findsNothing);
  });

  testWidgets('a damaged model of prepared files shows with a question, and is '
      'fetched anew', (tester) async {
    core.installed[meaningEntry.file] = meaningDir;
    final FilesPage page = FilesPage(
      tester,
      MeaningIndex(meaningIs(KnowledgeMeaningState.ready, understood: 37000)),
      kept: wishedMeaning(),
      meaning: meaningStore(),
    );
    await page.open();
    expect(find.text(_en.filesMeaningReady), findsOneWidget);
    await page.ask('When does it end?');
    await page.say(<KnowledgeEvent>[
      sourcesEvent(
        found(
          places: <KnowledgePlace>[place(1)],
          wordsOnly: const KnowledgeFailure(
            kind: KnowledgeFailureKind.model,
            text: TextFailureKind.modelLoadFailed,
          ),
        ),
      ),
      pieceEvent('In May [1].'),
      doneEvent(),
    ]);
    expect(find.text(_en.filesMeaningReady), findsNothing);
    // Neither a first look nor a count asked the model, so they prove nothing.
    await page.ask('How many files are there?');
    await page.say(<KnowledgeEvent>[
      sourcesEvent(found(preliminary: true)),
      sourcesEvent(found(counted: 3)),
      doneEvent(),
    ]);
    await page.tapText(_en.filesMeaningRenew);
    expect(core.log, <String>['download ${meaningEntry.name}']);
  });

  group('the preparing', () {
    setUp(() => core.installed[meaningEntry.file] = meaningDir);

    testWidgets('begins after the reading, and says so', (tester) async {
      final FilesPage page = FilesPage(
        tester,
        _read(waiting: 20),
        kept: wishedMeaning(),
        meaning: meaningStore(),
      );
      await page.open();
      expect(find.text(_en.filesMeaningAfterReading), findsOneWidget);
    });

    testWidgets('is stopped and goes on, with the figure it stands at', (
      tester,
    ) async {
      final FilesPage page = FilesPage(
        tester,
        MeaningIndex(meaningIs(KnowledgeMeaningState.making, understood: 1200)),
        kept: wishedMeaning(stopped: true),
        meaning: meaningStore(),
      );
      await page.open();
      expect(find.text(_en.filesMeaningHeld(1200, 37000)), findsOneWidget);
      await page.tapText(_en.filesGoOn);
      expect(page.index.calls.last, 'understand');
      page.index.tell(
        state: KnowledgeJobState.paused,
        handled: 1300,
        total: 37000,
      );
      await page.settle();
      expect(
        find.text(_en.filesUnderstandingRests(1300, 37000)),
        findsOneWidget,
      );
      expect(find.text(_en.filesMeaningMaking), findsNothing);
    });

    testWidgets('says at its end that it is done', (tester) async {
      final MeaningIndex index = MeaningIndex(
        meaningIs(KnowledgeMeaningState.making),
      );
      final FilesPage page = FilesPage(
        tester,
        index,
        kept: wishedMeaning(),
        meaning: meaningStore(),
      );
      await page.open();
      index.says = meaningIs(KnowledgeMeaningState.ready, understood: 37000);
      await tester.runAsync(index.end);
      await page.settle();
      expect(find.text(_en.filesMeaningReady), findsOneWidget);
      expect(find.text(_en.filesMeaningMaking), findsNothing);
    });

    testWidgets('of nothing is not called done', (tester) async {
      final FilesPage page = FilesPage(
        tester,
        MeaningIndex(
          meaningIs(KnowledgeMeaningState.ready, passages: 0),
          waiting: 20,
        ),
        kept: wishedMeaning(),
        meaning: meaningStore(),
      );
      await page.open();
      expect(find.text(_en.filesMeaningReady), findsNothing);
      expect(find.text(_en.filesMeaningAfterReading), findsOneWidget);
    });

    testWidgets('is no fault of the search until it is done', (tester) async {
      final FilesPage page = FilesPage(
        tester,
        _read(),
        kept: wishedMeaning(),
        meaning: meaningStore(),
      );
      await page.open();
      for (final (KnowledgeFailureKind why, String words)
          in <(KnowledgeFailureKind, String)>[
            (KnowledgeFailureKind.nothingUnderstood, _en.filesWordsOnlyYet),
            (KnowledgeFailureKind.meaningChanged, _en.filesWordsOnlyYet),
            (KnowledgeFailureKind.meaningFails, _en.filesWordsOnly),
          ]) {
        await page.ask('When does it end?');
        await page.say(<KnowledgeEvent>[
          sourcesEvent(
            found(places: <KnowledgePlace>[place(1)], wordsOnly: refusal(why)),
          ),
          pieceEvent('In May [1].'),
          doneEvent(),
        ]);
        expect(find.textContaining(words), findsOneWidget, reason: why.name);
        await page.tapText('New conversation');
      }
    });
  });

  testWidgets('off, a model that was kept says its size, and can be deleted', (
    tester,
  ) async {
    final Directory own = Directory.systemTemp.createTempSync('meaning');
    addTearDown(() => own.deleteSync(recursive: true));
    final Directory model = Directory('${own.path}/m')..createSync();
    File('${model.path}/w').writeAsBytesSync(List<int>.filled(2000000, 1));
    core.installed[meaningEntry.file] = model.path;
    final File inTheWay = File('${model.path}.old')..createSync();
    final FilesPage page = FilesPage(tester, _read(), meaning: meaningStore());
    await page.open();
    expect(
      find.text(_en.filesMeaningKept(sizeWords(2000000, _en))),
      findsOneWidget,
    );
    await page.tapText(_en.filesMeaningErase);
    // It asks for a few seconds, as the core closes the file late.
    await tester.pump(const Duration(seconds: 4));
    await page.settle();
    expect(find.text(_en.filesMeaningInUse), findsOneWidget);
    inTheWay.deleteSync();
    await page.tapText(_en.filesMeaningErase);
    expect(find.text(_en.filesMeaningErase), findsNothing);
    expect(find.text(_en.filesMeaningInUse), findsNothing);
    expect(own.listSync(), isEmpty);
  });

  testWidgets('who has Ollama do it reads how to change that', (tester) async {
    final FilesPage page = FilesPage(
      tester,
      _read(),
      kept: meaningOfOllama(),
      meaning: meaningStore(),
    );
    await page.open();
    expect(isOn(tester), isTrue);
    expect(_toggle, findsOneWidget);
    expect(_download, findsNothing);
    expect(find.text(_en.filesMeaningOllama), findsOneWidget);

    core.meaning = const <TextModelEntry>[];
    final FilesPage without = FilesPage(
      tester,
      _read(),
      kept: meaningOfOllama(),
      meaning: meaningStore(),
    );
    await without.open();
    expect(isOn(tester), isTrue);
    expect(find.text(_en.filesMeaningOllama), findsNothing);
  });

  testWidgets('a model of Ollama that fails is not offered as a download', (
    tester,
  ) async {
    final FilesPage page = FilesPage(
      tester,
      _read(),
      kept: meaningOfOllama(),
      meaning: meaningStore(),
    );
    await page.open();
    await tester.runAsync(
      () => page.index.end(
        state: KnowledgeJobState.failed,
        failure: refusal(KnowledgeFailureKind.meaningFails),
      ),
    );
    await page.settle();
    expect(find.text(_en.filesFailMeaning), findsOneWidget);
    expect(find.text(_en.filesMeaningRenew), findsNothing);
    expect(find.text(_en.filesMeaningOllama), findsOneWidget);
  });

  testWidgets('whatever kept the model from starting, it can be fetched anew', (
    tester,
  ) async {
    core.installed[meaningEntry.file] = meaningDir;
    final FilesPage page = FilesPage(
      tester,
      _read()..refuses['open'] = refusal(KnowledgeFailureKind.internal),
      kept: wishedMeaning(),
      meaning: meaningStore(),
    );
    await page.open();
    expect(find.text(_en.filesMeaningBroken), findsOneWidget);
    expect(find.text(_en.filesMeaningRenew), findsOneWidget);
  });

  testWidgets('the keyboard alone turns it on, downloads and cancels', (
    tester,
  ) async {
    final FilesPage page = FilesPage(tester, _read(), meaning: meaningStore());
    await page.open();
    await _tabTo(tester, _toggle);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await page.settle();
    expect(isOn(tester), isTrue);
    await _tabTo(tester, _download);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await page.settle();
    expect(core.log, <String>['download ${meaningEntry.name}']);
    // The button of the download became the one that ends it, and the keyboard is still there.
    expect(_focused(_cancel), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await page.settle();
    expect(core.log.last, 'cancel');
    expect(_focused(_download), isTrue);
  });

  testWidgets('the keyboard stays on the switch while the index is opened '
      'anew, and the model is not deleted meanwhile', (tester) async {
    core.installed[meaningEntry.file] = meaningDir;
    final FilesPage page = FilesPage(
      tester,
      _read(waiting: 20),
      meaning: meaningStore(),
    );
    await page.open();
    await _tabTo(tester, _toggle);
    for (final bool on in <bool>[true, false]) {
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await page.settle();
      // The reading still has to finish its file.
      expect((isOn(tester), page.reader.opensAnew), (on, true));
      expect(_focused(_toggle), isTrue);
    }
    final Finder erase = find.widgetWithText(TextButton, _en.filesMeaningErase);
    expect(tester.widget<TextButton>(erase).enabled, isFalse);
    await tester.runAsync(
      () => page.index.end(state: KnowledgeJobState.stopped),
    );
    await page.settle();
    expect(tester.widget<TextButton>(erase).enabled, isTrue);
    expect(isOn(tester), isFalse);
  });

  testWidgets('a screen reader hears what the switch led to', (tester) async {
    final SemanticsHandle semantics = tester.ensureSemantics();
    final FilesPage page = await offered(tester);
    bool live(String words) =>
        tester.getSemantics(find.text(words)).flagsCollection.isLiveRegion;
    expect(live(_en.filesMeaningNeeds('283\u00A0MB')), isTrue);
    core.lingers = true;
    await page.tap(_download);
    core.progress(100000000);
    await page.settle();
    expect(live('Downloading and checking: 100 of 283 MB'), isFalse);
    core.progress(meaningBytes);
    await page.settle();
    expect(live(_en.aiModelUnpacking), isTrue);
    core.fail(TextModelFailureKind.unreachable);
    await page.settle();
    expect(live(_en.aiModelFailedNetwork), isTrue);
    semantics.dispose();
  });
}
