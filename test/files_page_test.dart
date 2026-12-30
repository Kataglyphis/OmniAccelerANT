// The Files mode over a scripted index: every state a person meets, from the first folder to the answer.
@TestOn('vm')
library;

import 'dart:async';

import 'package:anthology_test_support/fake_file_actions.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/files/files_words.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/files/job_card.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/files/source_tile.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/native_model_store.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/playground_settings.dart';
import 'package:omni_accelerant/l10n/app_localizations_en.dart';
import 'package:omni_accelerant/src/rust/api/knowledge.dart';
import 'package:omni_accelerant/src/rust/api/text.dart';
import 'package:omni_accelerant/src/rust/api/text_models.dart';
import 'package:omni_accelerant/src/rust/frb_generated.dart';

import 'support/fake_knowledge.dart';
import 'support/files_page.dart';

const TextModelEntry _qwen = TextModelEntry(
  name: 'qwen3_0_6b-cpu',
  file: 'qwen.tar.xz',
  sha256: 'ef',
  url: 'https://example.invalid/qwen.tar.xz',
);

/// One model for this computer.
class _Models extends Fake implements RustLibApi {
  bool downloaded = true;

  @override
  List<TextModelEntry> crateApiTextModelsTextModelCatalog() =>
      const <TextModelEntry>[_qwen];

  @override
  String? crateApiTextModelsTextModelInstalled({
    required TextModelEntry entry,
    required String root,
  }) => downloaded ? '/models/qwen3_0_6b-cpu' : null;
}

/// A folder with a hundred files read and [waiting] more to come.
FakeKnowledge _read({int waiting = 0}) => FakeKnowledge(
  begun: true,
  holds: <KnowledgeSource>[readFolder(waiting: waiting)],
);

final Finder _path = find.byKey(const ValueKey<String>('filesPath'));

void main() {
  final _Models core = _Models();
  setUpAll(() => RustLib.initMock(api: core));

  testWidgets('what was read is fetched before the eyes of the person', (
    tester,
  ) async {
    final Completer<void> opened = Completer<void>();
    final FilesPage page = FilesPage(tester, _read()..startedWaits = opened);
    await page.open();
    expect(find.text('Fetching what the app has read'), findsOneWidget);
    opened.complete();
    await page.settle();
    expect(find.text('Fetching what the app has read'), findsNothing);
    expect(find.text('What do you want to know?'), findsOneWidget);
  });

  group('without a folder', () {
    testWidgets('the page says what this is, and one button starts it', (
      tester,
    ) async {
      final FilesPage page = FilesPage(tester, FakeKnowledge());
      await page.open();
      expect(find.text('Ask your own files'), findsOneWidget);
      expect(
        find.textContaining('Nothing of it leaves this computer.'),
        findsOneWidget,
      );
      expect(find.byType(FilledButton), findsOneWidget);
      expect(page.index.calls, isEmpty);

      await page.tapText('Choose a folder');
      expect(page.index.calls, isEmpty, reason: 'the dialog was cancelled');
      page.actions.folder = '/home/me/Papers';
      await page.tapText('Choose a folder');
      expect(page.index.calls, <String>[
        'open',
        'add /home/me/Papers',
        'look 1',
      ]);
    });

    testWidgets('a path can be typed or pasted, in quotes too', (tester) async {
      final FilesPage page = FilesPage(tester, FakeKnowledge());
      await page.open();
      await tester.enterText(_path, r' "\\server\papers" ');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await page.settle();
      expect(page.index.calls, contains(r'add \\server\papers'));
    });

    testWidgets('a wrong path is told at its field, and stays there', (
      tester,
    ) async {
      final FilesPage page = FilesPage(tester, FakeKnowledge());
      await page.open();
      page.index.refuses['add'] = refusal(KnowledgeFailureKind.folderMissing);
      await tester.enterText(_path, '/nowhere');
      await page.tap(find.byTooltip('Take this folder'));
      expect(
        find.descendant(
          of: _path,
          matching: find.textContaining('cannot find this folder'),
        ),
        findsOneWidget,
      );
      expect(find.text('/nowhere'), findsOneWidget);
    });

    testWidgets('a dialog that does not open leaves the path', (tester) async {
      final FilesPage page = _BrokenDialogPage(tester, FakeKnowledge());
      await page.open();
      await page.tapText('Choose a folder');
      expect(find.textContaining('Type the path instead.'), findsOneWidget);
    });
  });

  testWidgets('while it counts, the page says so and can stop it', (
    tester,
  ) async {
    final FilesPage page = FilesPage(tester, FakeKnowledge());
    await page.open();
    page.actions.folder = '/home/me/Papers';
    await page.tapText('Choose a folder');
    page.index.tell(handled: 1200);
    await page.settle();
    expect(
      find.text('Counting the files in “Papers”: 1,200 so far'),
      findsOneWidget,
    );
    expect(find.text('So far no file was opened.'), findsOneWidget);
    await page.tapText('Stop');
    expect(page.index.calls.last, 'stop');
    await tester.runAsync(
      () => page.index.end(
        state: KnowledgeJobState.stopped,
        holds: <KnowledgeSource>[
          folder(
            looked: false,
            counts: <KnowledgeCount>[],
            doubt: const KnowledgeDoubt(
              kind: KnowledgeDoubtKind.stopped,
              missing: 0,
              known: 0,
            ),
          ),
        ],
      ),
    );
    await page.settle();
    expect(find.textContaining('did not end'), findsOneWidget);
    await page.tapText('Count again');
    expect(page.index.calls.last, 'look 1');
  });

  group('a counted folder', () {
    final List<KnowledgeCount> mixed = <KnowledgeCount>[
      count(1200),
      count(30, kind: KnowledgeFileKind.mail, bytes: 2000000),
      count(40, kind: KnowledgeFileKind.photo, state: KnowledgeFileState.later),
      count(2, kind: KnowledgeFileKind.film, state: KnowledgeFileState.later),
      count(
        5,
        kind: KnowledgeFileKind.other,
        state: KnowledgeFileState.unsupported,
      ),
    ];

    FakeKnowledge counted({
      List<String> crowded = const <String>[],
      List<KnowledgeCount>? counts,
    }) => FakeKnowledge(
      begun: true,
      holds: <KnowledgeSource>[
        folder(crowded: crowded, counts: counts ?? mixed),
      ],
    );

    testWidgets('is told by kinds, reasons and room, and not read yet', (
      tester,
    ) async {
      final FilesPage page = FilesPage(tester, counted());
      await page.open();
      for (final String words in <String>[
        '“Papers” holds 1,277 files.',
        'PDF documents',
        '1,200 files, 34 MB',
        'Saved e-mails',
        'Photos, sound and videos: the app reads only text',
        '42 files',
        'The app does not know this kind of file',
        'For the search the app keeps about 9.1 MB on this computer; 300 GB are free.',
      ]) {
        expect(find.text(words), findsOneWidget, reason: words);
      }
      expect(page.index.calls, <String>['open']);
      await page.tapText('Read now');
      expect(page.index.calls.skip(1), <String>[
        'approve 1 skip [] apart []',
        'read',
      ]);
    });

    testWidgets('can be sent away again before anything is read', (
      tester,
    ) async {
      final FilesPage page = FilesPage(tester, counted());
      await page.open();
      await page.tapText('Do not read');
      expect(page.index.calls.last, 'remove 1');
      expect(find.text('Ask your own files'), findsOneWidget);
    });

    testWidgets('says when the room is too little, or not known', (
      tester,
    ) async {
      final FilesPage page = FilesPage(tester, counted()..free = 2000000);
      await page.open();
      expect(find.textContaining('That is not enough room.'), findsOneWidget);
      final FilesPage other = FilesPage(tester, counted()..free = null);
      await other.open();
      expect(find.textContaining('are free'), findsNothing);
      expect(find.textContaining('That is not enough room.'), findsNothing);
    });

    testWidgets('offers its very large folders to leave out or keep apart', (
      tester,
    ) async {
      final FilesPage page = FilesPage(
        tester,
        counted(crowded: <String>['Manuals', 'Old mails']),
      );
      await page.open();
      expect(find.text('Very large folders'), findsOneWidget);
      await page.tapText('Read “Old mails”');
      await page.tap(find.text('Keep it apart').first);
      await page.tapText('Read now');
      expect(page.index.calls[1], 'approve 1 skip [Old mails] apart []');
    });

    testWidgets('keeps a very large folder apart unless told otherwise', (
      tester,
    ) async {
      final FilesPage page = FilesPage(
        tester,
        counted(crowded: <String>['', 'Manuals']),
      );
      await page.open();
      expect(find.text('Keep this whole folder apart'), findsOneWidget);
      await page.tapText('Read now');
      expect(page.index.calls[1], 'approve 1 skip [] apart [, Manuals]');
    });

    testWidgets('lets any of its folders be left out', (tester) async {
      final FilesPage page = FilesPage(
        tester,
        counted()
          ..below = <KnowledgeFolder>[
            KnowledgeFolder(
              path: 'Private',
              files: 7,
              documents: 7,
              bytes: BigInt.from(3000000),
            ),
          ],
      );
      await page.open();
      await page.tapText('Leave folders out');
      expect(find.text('7 files, 3 MB'), findsOneWidget);
      await page.tapText('Private');
      await page.tapText('Read now');
      expect(page.index.calls[1], 'approve 1 skip [Private] apart []');
    });

    testWidgets('says how many of its folders stayed shut', (tester) async {
      final FilesPage page = FilesPage(tester, FakeKnowledge());
      page.actions.folder = '/home/me/Papers';
      await page.open();
      await page.tapText('Choose a folder');
      await tester.runAsync(
        () => page.index.end(
          holds: <KnowledgeSource>[
            folder(
              counts: <KnowledgeCount>[
                count(120),
                count(2, state: KnowledgeFileState.empty),
              ],
            ),
          ],
          unreadableFolders: 3,
        ),
      );
      await page.settle();
      expect(
        find.textContaining('3 folders in it could not be opened'),
        findsOneWidget,
      );
      expect(find.text('There is no text in them'), findsOneWidget);
      expect(find.text('2 files'), findsOneWidget);
      // The same line stays with the folder after the card is gone.
      await page.tapText('Read now');
      await page.tapText('Your folders');
      expect(
        find.textContaining('3 folders in it could not be opened'),
        findsOneWidget,
      );
    });

    testWidgets('needs less room for each folder that is left out', (
      tester,
    ) async {
      final FilesPage page = FilesPage(
        tester,
        counted(
            counts: <KnowledgeCount>[
              count(100, kind: KnowledgeFileKind.text, bytes: 40000000000),
            ],
          )
          ..free = 50000000000
          ..below = <KnowledgeFolder>[
            for (final (String path, int bytes) in <(String, int)>[
              ('Backups', 30000000000),
              ('Letters', 10000000000),
            ])
              KnowledgeFolder(
                path: path,
                files: 50,
                documents: 50,
                bytes: BigInt.from(bytes),
              ),
          ],
      );
      await page.open();
      expect(find.textContaining('about 80 GB'), findsOneWidget);
      expect(find.textContaining('not enough room'), findsOneWidget);
      await page.tapText('Leave folders out');
      await page.tapText('Backups');
      expect(find.textContaining('about 20 GB'), findsOneWidget);
      expect(find.textContaining('not enough room'), findsNothing);
    });

    testWidgets('shows thousands of folders without a wait', (tester) async {
      final FilesPage page = FilesPage(
        tester,
        counted()
          ..below = <KnowledgeFolder>[
            for (int n = 0; n < 5000; n++)
              KnowledgeFolder(
                path: 'Year $n',
                files: 1,
                documents: 1,
                bytes: BigInt.one,
              ),
          ],
      );
      await page.open();
      await page.tapText('Leave folders out');
      expect(find.text('Year 0'), findsOneWidget);
      expect(
        find.byType(CheckboxListTile, skipOffstage: false).evaluate().length,
        lessThan(40),
      );
      await tester.scrollUntilVisible(
        find.text('Year 60'),
        300,
        scrollable: find.descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        ),
      );
      await page.tapText('Year 60');
      await page.tapText('Read now');
      expect(page.index.calls[1], 'approve 1 skip [Year 60] apart []');
    });

    testWidgets('with nothing to read says so, and has no button to read', (
      tester,
    ) async {
      final FilesPage page = FilesPage(
        tester,
        counted(counts: <KnowledgeCount>[mixed[2]]),
      );
      await page.open();
      expect(find.textContaining('nothing in it that'), findsOneWidget);
      expect(find.text('Read now'), findsNothing);
      final FilesPage empty = FilesPage(
        tester,
        counted(counts: <KnowledgeCount>[]),
      );
      await empty.open();
      expect(find.text('“Papers” holds no files.'), findsOneWidget);
      expect(find.text('Read now'), findsNothing);
    });
  });

  group('while it reads', () {
    testWidgets('the page says how far it is, rests and goes on', (
      tester,
    ) async {
      final FilesPage page = FilesPage(tester, _read(waiting: 20));
      await page.open();
      expect(find.text('The reading begins'), findsOneWidget);
      page.index.tell(handled: 5, total: 20, secondsLeft: 300);
      await page.settle();
      expect(
        find.text('Reading: 5 of 20 files, about 5 minutes left'),
        findsOneWidget,
      );
      await page.tapText('Pause');
      expect(page.index.calls.last, 'pause');
      page.index.tell(state: KnowledgeJobState.paused, handled: 5, total: 20);
      await page.settle();
      expect(find.text('Paused after 5 of 20 files'), findsOneWidget);
      await page.tapText('Go on');
      expect(page.index.calls.last, 'unpause');
    });

    testWidgets('files that are still being copied are read by themselves', (
      tester,
    ) async {
      final FilesPage page = FilesPage(tester, _read(waiting: 2));
      await page.open();
      await tester.runAsync(() => page.index.end(leftWaiting: 2));
      await page.settle();
      expect(
        find.textContaining('2 files are brand new or in use.'),
        findsOneWidget,
      );
      await tester.pump(const Duration(minutes: 3));
      expect(page.index.running, KnowledgeJobKind.look);
      await tester.runAsync(page.index.end);
      await page.settle();
      expect(page.index.running, KnowledgeJobKind.read);
      await tester.runAsync(() => page.index.end(leftWaiting: 2));
      await page.settle();
      expect(find.textContaining('2 files could not be read.'), findsOneWidget);
      await page.tapText('Try again');
      expect(page.index.running, KnowledgeJobKind.look);
    });

    testWidgets('a person can end it and read on later', (tester) async {
      final FilesPage page = FilesPage(tester, _read(waiting: 20));
      await page.open();
      await page.tapText('Stop');
      await tester.runAsync(
        () => page.index.end(state: KnowledgeJobState.stopped),
      );
      await page.settle();
      expect(
        find.text('You ended the reading. 20 files are still unread.'),
        findsOneWidget,
      );
      await page.tapText('Read on');
      expect(page.index.running, KnowledgeJobKind.read);
    });

    testWidgets('a folder that is away is told without an alarm', (
      tester,
    ) async {
      final FilesPage page = FilesPage(tester, _read(waiting: 20));
      await page.open();
      page.index.tell(
        state: KnowledgeJobState.folderMissing,
        handled: 5,
        total: 20,
        missing: <int>[1],
      );
      await page.settle();
      expect(
        find.textContaining('“Papers” cannot be reached right now.'),
        findsOneWidget,
      );
      expect(
        find.textContaining('the app goes on when the folder'),
        findsOneWidget,
      );
      expect(find.text('Try again'), findsNothing);
      expect(find.byIcon(Icons.error_outline), findsNothing);
    });

    testWidgets('a folder that a count does not find asks for another try', (
      tester,
    ) async {
      final FilesPage page = FilesPage(tester, _read());
      await page.open();
      await page.tapText('Your folders');
      await page.tapText('Look for new files');
      await tester.runAsync(
        () => page.index.end(
          state: KnowledgeJobState.failed,
          failure: refusal(KnowledgeFailureKind.folderMissing, source: 1),
        ),
      );
      await page.settle();
      expect(
        find.textContaining('try again when the folder is back'),
        findsOneWidget,
      );
      await page.tapText('Try again');
      expect(page.index.calls.last, 'look 1');
    });

    testWidgets('files that hang ask for a new start of the app', (
      tester,
    ) async {
      final FilesPage page = FilesPage(tester, _read(waiting: 20));
      await page.open();
      await tester.runAsync(
        () => page.index.end(state: KnowledgeJobState.stuck),
      );
      await page.settle();
      expect(
        find.textContaining('Close the app and open it again'),
        findsOneWidget,
      );
    });

    testWidgets('the text field stands where it stands without a reading', (
      tester,
    ) async {
      final FilesPage page = FilesPage(tester, _read(waiting: 20));
      await page.open(size: const Size(1280, 900));
      page.index.tell(handled: 5, total: 20);
      await page.settle();
      final double during = tester.getRect(page.field).bottom;
      await tester.runAsync(
        () => page.index.end(holds: <KnowledgeSource>[readFolder()]),
      );
      await page.settle();
      expect(find.byType(JobCard), findsNothing);
      expect(tester.getRect(page.field).bottom, closeTo(during, 4));
    });

    testWidgets('questions wait for the first file, not for the last', (
      tester,
    ) async {
      final FakeKnowledge index = FakeKnowledge(
        begun: true,
        holds: <KnowledgeSource>[readFolder(read: 0, waiting: 20)],
      );
      final FilesPage page = FilesPage(tester, index);
      await page.open();
      expect(find.text('What do you want to know?'), findsNothing);
      index.tell(handled: 1, total: 20);
      await page.settle();
      expect(find.text('What do you want to know?'), findsOneWidget);
    });
  });

  group('an answer', () {
    final KnowledgeFound two = found(
      places: <KnowledgePlace>[
        place(1, also: 2),
        place(
          2,
          path: 'web/offer.html',
          page: null,
          excerpt: '**Not bold** [here](https://example.invalid)',
          mayOpen: false,
        ),
      ],
    );

    Future<FilesPage> asked(
      WidgetTester tester, {
      String question = 'When does the contract end?',
      int waiting = 0,
    }) async {
      final FilesPage page = FilesPage(tester, _read(waiting: waiting));
      await page.open();
      await page.ask(question);
      return page;
    }

    Future<void> say(FilesPage page, List<KnowledgeEvent> events) async {
      events.forEach(page.index.answer!.add);
      if (events.last.kind != KnowledgeEventKind.piece &&
          events.last.kind != KnowledgeEventKind.sources) {
        await page.tester.runAsync(() => page.index.answer!.close());
      }
      await page.settle();
    }

    testWidgets('shows its sources first, then the words', (tester) async {
      final FilesPage page = await asked(tester);
      expect(find.text('Searching your files'), findsOneWidget);
      await say(page, <KnowledgeEvent>[sourcesEvent(two)]);
      expect(find.text('The answer is being written'), findsOneWidget);
      expect(find.text('Found in these files'), findsOneWidget);
      expect(find.text('car.pdf'), findsOneWidget);
      expect(
        find.text('page 3 · Mar 12, 2024 · Papers · 2 more files say the same'),
        findsOneWidget,
      );
      expect(find.text('Mar 12, 2024 · Papers'), findsOneWidget);
      expect(
        find.text('**Not bold** [here](https://example.invalid)'),
        findsOneWidget,
        reason: "a stranger's text is never rendered",
      );
      await say(page, <KnowledgeEvent>[pieceEvent('On 31 May [1].')]);
      expect(
        find.textContaining('On 31 May', findRichText: true),
        findsOneWidget,
      );
      expect(find.text('The answer is being written'), findsNothing);
      await say(page, <KnowledgeEvent>[doneEvent(shown: 2)]);
      expect(find.byType(LinearProgressIndicator), findsNothing);
    });

    testWidgets('a number leads to its source', (tester) async {
      final FilesPage page = await asked(tester);
      await say(page, <KnowledgeEvent>[
        sourcesEvent(two),
        pieceEvent('In the offer [2].'),
        doneEvent(cited: <int>[2], shown: 2),
      ]);
      SourceTile tile(int number) => tester.widget<SourceTile>(
        find.byWidgetPredicate((w) => w is SourceTile && w.number == number),
      );
      expect(tile(2).marked, isFalse);
      await tester.tapOnText(find.textRange.ofSubstring('[2]').first);
      await page.settle();
      expect((tile(1).marked, tile(2).marked), (false, true));
    });

    testWidgets("a link of the model's own leads nowhere", (tester) async {
      final FilesPage page = await asked(tester);
      await say(page, <KnowledgeEvent>[
        sourcesEvent(two),
        pieceEvent(
          // As long as the page's own links before their number.
          'Look [outside](https://2) or [nowhere](#source-x).',
        ),
        doneEvent(cited: <int>[], shown: 2),
      ]);
      for (final String link in <String>['outside', 'nowhere']) {
        await tester.tapOnText(find.textRange.ofSubstring(link));
        await page.settle();
        expect(tester.takeException(), isNull, reason: link);
      }
      expect(
        tester
            .widgetList<SourceTile>(find.byType(SourceTile))
            .where((SourceTile tile) => tile.marked),
        isEmpty,
      );
      expect(
        find.text(
          'The model names no source for this. Check it in the files below.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('a file opens, or its folder where that is safer', (
      tester,
    ) async {
      final FilesPage page = await asked(tester);
      await say(page, <KnowledgeEvent>[sourcesEvent(two), doneEvent()]);
      await page.tapText('Open');
      await page.tapText('Show folder');
      expect(page.index.calls.skip(1), <String>['show 1', 'show 2']);
      page.index.showFails = refusal(KnowledgeFailureKind.noSuchFile);
      await page.tapText('Open');
      expect(
        find.text('This file has changed since the answer. Ask again.'),
        findsOneWidget,
      );
    });

    testWidgets('a long excerpt opens on request', (tester) async {
      final FilesPage page = await asked(tester);
      final String long = List<String>.filled(80, 'word').join(' ');
      await say(page, <KnowledgeEvent>[
        sourcesEvent(
          found(places: <KnowledgePlace>[place(1, excerpt: 'Bank\n\n$long')]),
        ),
        doneEvent(),
      ]);
      expect(tester.widget<Text>(find.text('Bank $long')).maxLines, 3);
      await page.tapText('Show more');
      expect(tester.widget<Text>(find.text('Bank\n\n$long')).maxLines, isNull);
    });

    testWidgets('nothing that fits is said, and nothing made up', (
      tester,
    ) async {
      final FilesPage page = await asked(tester, waiting: 5);
      await say(page, <KnowledgeEvent>[
        sourcesEvent(found(byName: <KnowledgeFile>[file(4, path: 'tax.pdf')])),
        doneEvent(cited: <int>[], shown: 0),
      ]);
      expect(
        find.textContaining('found nothing in your files', findRichText: true),
        findsOneWidget,
      );
      expect(
        find.textContaining('has not read everything yet', findRichText: true),
        findsOneWidget,
      );
      expect(find.text('Only the name of these files fits'), findsOneWidget);
      expect(find.text('tax.pdf'), findsOneWidget);
    });

    testWidgets('a question from before the last file is worth another try', (
      tester,
    ) async {
      final FilesPage page = await asked(tester, waiting: 5);
      await say(page, <KnowledgeEvent>[
        sourcesEvent(found()),
        doneEvent(cited: <int>[], shown: 0),
      ]);
      await tester.runAsync(
        () => page.index.end(holds: <KnowledgeSource>[readFolder()]),
      );
      await page.settle();
      expect(
        find.textContaining('read more since your', findRichText: true),
        findsOneWidget,
      );
      expect(
        find.textContaining('has not read everything', findRichText: true),
        findsNothing,
      );
    });

    testWidgets('files with orders to a model are named', (tester) async {
      final FilesPage page = await asked(tester);
      await say(page, <KnowledgeEvent>[
        sourcesEvent(
          found(
            places: <KnowledgePlace>[place(1)],
            withheld: <KnowledgeFile>[file(9, path: 'mails/spam.eml')],
            wordsOnly: refusal(KnowledgeFailureKind.meaningFails),
          ),
        ),
        doneEvent(),
      ]);
      expect(
        find.text(
          'Left out because they hold commands for a language model: spam.eml',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('looked for your words only'), findsOneWidget);
    });

    testWidgets('without a word is said to be empty', (tester) async {
      final FilesPage page = await asked(tester);
      await say(page, <KnowledgeEvent>[
        sourcesEvent(two),
        doneEvent(cited: <int>[], shown: 2),
      ]);
      expect(find.textContaining('wrote no answer'), findsOneWidget);
      expect(find.text('car.pdf'), findsOneWidget);
    });

    testWidgets('has its question at the top while it grows', (tester) async {
      final FilesPage page = await asked(tester);
      final List<KnowledgeEvent> whole = <KnowledgeEvent>[
        sourcesEvent(
          found(
            places: <KnowledgePlace>[for (int id = 1; id < 12; id++) place(id)],
          ),
        ),
        pieceEvent('In May [1].'),
        doneEvent(),
      ];
      await say(page, whole);
      await page.ask('And the other one?');
      for (final KnowledgeEvent event in whole) {
        await say(page, <KnowledgeEvent>[event]);
      }
      final Finder question = find.text('And the other one?');
      final double top = tester
          .getTopLeft(
            find.byWidget(Scrollable.of(tester.element(question)).widget),
          )
          .dy;
      expect(tester.getTopLeft(question).dy - top, inInclusiveRange(0, 60));
    });

    testWidgets('stays where the reader moved it while the reading goes on', (
      tester,
    ) async {
      final FilesPage page = await asked(tester, waiting: 20);
      await say(page, <KnowledgeEvent>[
        sourcesEvent(
          found(
            places: <KnowledgePlace>[for (int id = 1; id < 12; id++) place(id)],
          ),
        ),
        pieceEvent('In May [1].'),
        doneEvent(),
      ]);
      final ScrollPosition list = Scrollable.of(
        tester.element(find.byType(SourceTile).first),
      ).position;
      final double start = list.pixels;
      // What the arrow keys and a click beside the scroll bar's thumb do.
      await list.moveTo(start + 200);
      page.index.tell(handled: 1, total: 20);
      await page.settle();
      expect(list.pixels, start + 200);
      await page.ask('And the other one?');
      await page.settle();
      expect(list.pixels, isNot(start + 200), reason: 'a new question shows');
    });

    testWidgets('can be stopped, and cut short is said', (tester) async {
      final FilesPage page = await asked(tester);
      await page.tap(find.byTooltip('Stop'));
      expect(page.index.calls.last, 'askStop');
      await say(page, <KnowledgeEvent>[
        doneEvent(cited: <int>[], shown: 0, finish: TextFinishReason.cancelled),
      ]);
      expect(find.text('Stopped'), findsOneWidget);
      expect(
        find.textContaining('found nothing', findRichText: true),
        findsNothing,
      );
      await page.ask('Again?');
      await say(page, <KnowledgeEvent>[
        sourcesEvent(two),
        pieceEvent('It [1]'),
        doneEvent(finish: TextFinishReason.length),
      ]);
      expect(find.text('The answer is cut off here.'), findsOneWidget);
    });

    testWidgets('a question that goes on follows, and a new start clears', (
      tester,
    ) async {
      final FilesPage page = await asked(tester);
      await say(page, <KnowledgeEvent>[
        sourcesEvent(two),
        pieceEvent('In May [1].'),
        doneEvent(),
      ]);
      await page.ask('And what does it cost?');
      expect(page.index.questions.last.before?.answer, 'In May [1].');
      await say(page, <KnowledgeEvent>[
        failedEvent(refusal(KnowledgeFailureKind.nothingFits)),
      ]);
      expect(
        find.text(
          'This question is too long for the model. Ask a shorter one.',
        ),
        findsOneWidget,
      );
      await page.tapText('New conversation');
      expect(find.text('What do you want to know?'), findsOneWidget);
    });
  });

  group('a model elsewhere', () {
    testWidgets('is refused with the reason and a model of this computer', (
      tester,
    ) async {
      final FakeKnowledge index = _read()
        ..modelRefusal = refusal(KnowledgeFailureKind.notThisComputer);
      final NativeModelStore models = NativeModelStore(
        root: () async => '/models',
        archiveBytes: const <String, int>{'ef': 400000000},
      );
      addTearDown(models.dispose);
      final FilesPage page = FilesPage(tester, index);
      await page.open(
        models: models,
        settings: const PlaygroundSettings(
          baseUrl: 'https://example.invalid',
          model: 'big',
        ),
      );
      expect(
        find.textContaining('The chosen model runs on another computer.'),
        findsOneWidget,
      );
      expect(tester.widget<TextField>(page.field).enabled, isFalse);
      expect(
        find.text('Choose a model on this computer first'),
        findsOneWidget,
      );
      index.modelRefusal = null;
      await page.tapText('Use');
      expect(page.chat.settings.kind, PlaygroundSourceKind.local);
      expect(tester.widget<TextField>(page.field).enabled, isTrue);
      await page.ask('When?');
      expect(index.asked.single.modelDir, '/models/qwen3_0_6b-cpu');
    });

    testWidgets('no model at all closes the field as in the chat', (
      tester,
    ) async {
      final NativeModelStore models = NativeModelStore(
        root: () async => '/models',
        archiveBytes: const <String, int>{'ef': 400000000},
      );
      addTearDown(models.dispose);
      core.downloaded = false;
      addTearDown(() => core.downloaded = true);
      final FilesPage page = FilesPage(tester, _read());
      await page.open(
        models: models,
        settings: const PlaygroundSettings(kind: PlaygroundSourceKind.local),
      );
      expect(find.textContaining('Your files are ready.'), findsOneWidget);
      expect(tester.widget<TextField>(page.field).enabled, isFalse);
      expect(find.text('Download a model first'), findsOneWidget);
    });
  });

  group('the folders', () {
    testWidgets('can be renamed; a taken name is told in the dialog', (
      tester,
    ) async {
      final FilesPage page = FilesPage(tester, _read());
      await page.open();
      await page.tapText('Your folders');
      expect(find.text('100 of 100 files read'), findsOneWidget);
      expect(find.text('Last counted on Dec 30, 2026'), findsOneWidget);
      await page.tapText('Rename');
      page.index.refuses['rename'] = refusal(KnowledgeFailureKind.nameTaken);
      final Finder name = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      );
      await tester.enterText(name, 'Bills');
      await page.tap(find.widgetWithText(FilledButton, 'Rename'));
      expect(find.textContaining('already has this name'), findsOneWidget);
      await page.tap(find.widgetWithText(FilledButton, 'Rename'));
      expect(find.byType(AlertDialog), findsNothing);
      expect(page.index.calls.last, 'rename 1 Bills');
    });

    testWidgets('can be removed, and the files stay', (tester) async {
      final FilesPage page = FilesPage(tester, _read());
      await page.open();
      await page.tapText('Your folders');
      await page.tapText('Remove');
      expect(
        find.textContaining('The files themselves stay untouched.'),
        findsOneWidget,
      );
      await page.tapText('Cancel');
      expect(page.index.calls, <String>['open']);
      await page.tapText('Remove');
      await page.tap(find.widgetWithText(FilledButton, 'Remove'));
      expect(page.index.calls.last, 'remove 1');
      expect(find.text('Ask your own files'), findsOneWidget);
    });

    testWidgets('tell what is not read, why, and which files that are', (
      tester,
    ) async {
      final FilesPage page = FilesPage(
        tester,
        _read()
          ..notRead = <KnowledgeUnread>[
            KnowledgeUnread(
              reason: KnowledgeUnreadReason.locked,
              kind: KnowledgeFileKind.pdf,
              files: 21,
              bytes: BigInt.one,
            ),
          ]
          ..notReadFiles = <KnowledgeFile>[file(3, path: 'bank/2024.pdf')],
      );
      await page.open();
      await page.tapText('Your folders');
      await page.tapText('What is not read, and why');
      expect(find.text('21 files'), findsOneWidget);
      await page.tap(find.textContaining('Locked with a password.'));
      expect(find.text('bank/2024.pdf'), findsOneWidget);
      expect(find.text('and 20 more'), findsOneWidget);
    });

    testWidgets('say so when the names of those files do not come', (
      tester,
    ) async {
      final FilesPage page = FilesPage(
        tester,
        _read()
          ..notRead = <KnowledgeUnread>[
            KnowledgeUnread(
              reason: KnowledgeUnreadReason.locked,
              kind: KnowledgeFileKind.pdf,
              files: 21,
              bytes: BigInt.one,
            ),
          ]
          ..notReadFilesFail = refusal(KnowledgeFailureKind.storage),
      );
      await page.open();
      await page.tapText('Your folders');
      await page.tapText('What is not read, and why');
      await page.tap(find.textContaining('Locked with a password.'));
      expect(find.textContaining('Something went wrong'), findsOneWidget);
    });

    testWidgets('are looked at again, and a second one can come', (
      tester,
    ) async {
      final FilesPage page = FilesPage(tester, _read());
      await page.open();
      await page.tapText('Your folders');
      await page.tapText('Look for new files');
      expect(page.index.calls.last, 'look 1');
      page.index.tell(handled: 40);
      await page.settle();
      expect(
        find.text('Counting the files in “Papers”: 40 so far'),
        findsNWidgets(2),
        reason: 'the card at the top can be out of sight',
      );
      await tester.runAsync(page.index.end);
      page.actions.folder = '/mnt/usb/Photos';
      await page.tapText('Choose a folder');
      expect(page.index.calls, contains('add /mnt/usb/Photos'));
    });

    testWidgets('a further one is counted before the eyes of the person', (
      tester,
    ) async {
      final FilesPage page = FilesPage(tester, _read());
      await page.open(size: const Size(1000, 700));
      await page.tapText('Your folders');
      page.actions.folder = '/mnt/usb/Photos';
      await page.tapText('Choose a folder');
      page.index.tell(handled: 40);
      await tester.pump(const Duration(seconds: 1));
      expect(
        find
            .descendant(
              of: find.byType(JobCard),
              matching: find.textContaining('Counting the files'),
            )
            .hitTestable(),
        findsOneWidget,
      );
    });

    testWidgets('a folder that others lie in names the other one', (
      tester,
    ) async {
      final FilesPage page = FilesPage(tester, _read());
      await page.open();
      await page.tapText('Your folders');
      page.index.refuses['add'] = refusal(
        KnowledgeFailureKind.sourceOverlaps,
        source: 1,
      );
      page.actions.folder = '/home/me';
      await page.tapText('Choose a folder');
      expect(find.textContaining('Remove “Papers” first'), findsOneWidget);
    });

    testWidgets('files that vanished are forgotten only on request', (
      tester,
    ) async {
      final FilesPage page = FilesPage(
        tester,
        FakeKnowledge(
          begun: true,
          holds: <KnowledgeSource>[
            readFolder(
              doubt: const KnowledgeDoubt(
                kind: KnowledgeDoubtKind.manyMissing,
                missing: 80,
                known: 100,
              ),
            ),
          ],
        ),
      );
      await page.open();
      expect(find.textContaining('80 of 100 files'), findsOneWidget);
      await page.tapText('They are really gone');
      expect(page.index.calls.last, 'look 1 accept');
    });
  });

  group('the search by meaning', () {
    const KnowledgeMeaningModel bge = KnowledgeMeaningModel(
      baseUrl: 'http://127.0.0.1:11434',
      model: 'bge-m3:latest',
    );
    final Finder toggle = find.byKey(const ValueKey<String>('filesMeaning'));

    testWidgets('is offered with one switch where a model for it is', (
      tester,
    ) async {
      final FilesPage page = FilesPage(tester, _read()..offered = bge);
      await page.open();
      expect(tester.widget<SwitchListTile>(toggle).value, isFalse);
      await page.tap(toggle);
      expect(page.index.calls.skip(1), <String>[
        'open bge-m3:latest',
        'understand',
      ]);
      page.index.tell(handled: 3, total: 10);
      await page.settle();
      expect(find.textContaining('3 of 10 pieces of text'), findsOneWidget);
      expect(tester.widget<SwitchListTile>(toggle).value, isTrue);
      await tester.runAsync(
        () => page.index.end(
          state: KnowledgeJobState.failed,
          failure: const KnowledgeFailure(
            kind: KnowledgeFailureKind.model,
            text: TextFailureKind.endpointUnreachable,
          ),
        ),
      );
      await page.settle();
      expect(find.textContaining('Start its program'), findsOneWidget);
    });

    testWidgets('is not mentioned without one', (tester) async {
      final FilesPage page = FilesPage(tester, _read());
      await page.open();
      expect(toggle, findsNothing);
      expect(find.textContaining('meaning'), findsNothing);
    });
  });

  testWidgets(
    'each refusal stands on the page as a sentence, and can be tried again',
    (tester) async {
      final AppLocalizationsEn en = AppLocalizationsEn();
      for (final KnowledgeFailureKind kind in KnowledgeFailureKind.values) {
        // One that a busy index answers waits for its turn instead.
        if (kind == KnowledgeFailureKind.jobRunning) continue;
        final FakeKnowledge index = _read(waiting: 20);
        final FilesPage page = FilesPage(tester, index);
        index.refuses['open'] = refusal(kind);
        await page.open();
        expect(
          find.text(describeKnowledgeFailure(refusal(kind), en)),
          findsOneWidget,
          reason: kind.name,
        );
        await page.tapText('Try again');
        expect(index.running, KnowledgeJobKind.read, reason: kind.name);
        expect(find.text('Try again'), findsNothing, reason: kind.name);
      }
    },
  );

  testWidgets('the keyboard alone chooses a folder and asks', (tester) async {
    final FilesPage page = FilesPage(tester, FakeKnowledge());
    await page.open();
    page.actions.folder = '/home/me/Papers';
    final Finder choose = find.byKey(const ValueKey<String>('filesChoose'));
    for (
      int i = 0;
      i < 20 && !Focus.of(_inside(tester, choose)).hasFocus;
      i++
    ) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
    }
    expect(Focus.of(_inside(tester, choose)).hasFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await page.settle();
    expect(page.index.calls, contains('add /home/me/Papers'));
  });

  testWidgets('a screen reader hears which source a file is', (tester) async {
    final SemanticsHandle semantics = tester.ensureSemantics();
    final FilesPage page = FilesPage(tester, _read());
    await page.open();
    await page.ask('When?');
    page.index.answer!.add(
      sourcesEvent(found(places: <KnowledgePlace>[place(1)])),
    );
    await page.settle();
    expect(
      find.semantics.byPredicate((n) => n.label.startsWith('Source 1')),
      findsOne,
    );
    semantics.dispose();
  });
}

BuildContext _inside(WidgetTester tester, Finder button) =>
    tester.element(find.descendant(of: button, matching: find.byType(Icon)));

class _BrokenDialog extends FakeFileActions {
  @override
  Future<String?> pickFolder() => throw StateError('no dialog here');
}

class _BrokenDialogPage extends FilesPage {
  _BrokenDialogPage(super.tester, super.index);

  @override
  FakeFileActions get actions => _BrokenDialog();
}
