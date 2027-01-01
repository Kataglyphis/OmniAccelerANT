// Each state of the Files mode fits, reads and is named for a screen reader, in each width, theme and language.
@TestOn('vm')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/files/source_tile.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/playground_settings.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/rust/api/knowledge.dart';
import 'package:omni_accelerant/src/rust/api/text.dart' show TextFinishReason;

import 'support/fake_knowledge.dart';
import 'support/files_layout.dart';
import 'support/files_page.dart';

const String _longName = 'Insurance, contracts and everything of the flat';

FakeKnowledge _holding(KnowledgeSource source) =>
    FakeKnowledge(begun: true, holds: <KnowledgeSource>[source]);

final KnowledgeFound _much = found(
  places: <KnowledgePlace>[
    for (int id = 1; id <= 5; id++)
      place(
        id,
        path:
            'insurance/a_very_long_name_of_a_contract_without_a_space_$id.pdf',
        also: id,
        mayOpen: id != 2,
        excerpt: List<String>.filled(60, 'word').join(' '),
      ),
  ],
  byName: <KnowledgeFile>[file(6, path: 'tax/2024.pdf')],
  withheld: <KnowledgeFile>[file(7, path: 'mails/spam.eml')],
  wordsOnly: refusal(KnowledgeFailureKind.meaningFails),
);

/// The steps before an answer, and a file for each reason to know no text of it.
final KnowledgeFound _goneOn = found(
  places: <KnowledgePlace>[
    place(1),
    place(2, path: 'post/scan.pdf', excerpt: ''),
  ],
  steps: <KnowledgeStep>[
    step(
      KnowledgeStepKind.newest,
      about: '$_longName Electricity bill 2024',
      files: 12345,
    ),
    step(KnowledgeStepKind.readOn, place: 1),
  ],
  unread: <KnowledgeFile>[
    for (final KnowledgeFileState state in KnowledgeFileState.values)
      file(
        10 + state.index,
        path: 'post/a_very_long_name_of_a_file_nobody_read_${state.name}.pdf',
        state: state,
      ),
  ],
);

const String _bill =
    '🛢️ Heating oil for the house\nDelivered on 12 November 2025, 1,200 litres, with a hose of 40 metres\n'
    'Travel to the house: free of charge\nTotal: 1,176.00 euros\nPayable within 14 days';

/// The same bill six times, two of them with the lines that an answer comes from; [open] shows all of the first.
Future<void> _answeredWithMarks(FilesPage page, {required bool open}) async {
  await page.ask('When did the heating oil come, and what did it cost?');
  <KnowledgeEvent>[
    sourcesEvent(
      found(
        places: <KnowledgePlace>[
          for (int id = 1; id < 7; id++) place(id, excerpt: _bill),
        ],
      ),
    ),
    pieceEvent('On 12 November 2025, for 1,176 euros [1].'),
    doneEvent(
      shown: 6,
      evidence: <KnowledgeEvidence>[
        for (int number = 1; number < 3; number++)
          evidence(number, _bill, <String>[
            'Delivered on 12 November 2025, 1,200 litres, with a hose of 40 metres',
            'Total: 1,176.00 euros',
          ]),
      ],
    ),
  ].forEach(page.index.answer!.add);
  await page.settle();
  final Finder first = find.byType(SourceTile).first;
  final AppLocalizations l10n = AppLocalizations.of(
    page.tester.element(first),
  )!;
  if (open) {
    await page.tap(
      find.descendant(of: first, matching: find.text(l10n.filesMore)),
    );
  }
  await page.tester.ensureVisible(first);
}

/// In these the person has chosen no model.
const Set<String> _modelless = <String>{
  'counted without a model',
  'found without a model',
  'no model yet',
};

/// Each state: the index it starts from, and what happens once the page is open.
final Map<String, (FakeKnowledge Function(), Future<void> Function(FilesPage)?)>
_states =
    <String, (FakeKnowledge Function(), Future<void> Function(FilesPage)?)>{
      'no folder yet': (FakeKnowledge.new, null),
      'counting': (
        () => _holding(folder(name: _longName, looked: false)),
        (FilesPage page) async => page.index.tell(handled: 123456),
      ),
      'counted': (
        () => _holding(
          folder(
            name: _longName,
            crowded: <String>['Manuals of all machines/older ones'],
            counts: everyCount(files: 12345, bytes: 45600000000),
          ),
        )..free = 3000000000,
        null,
      ),
      'read, but for some files': (
        () => FakeKnowledge(
          begun: true,
          holds: <KnowledgeSource>[
            readFolder(name: _longName, waiting: 20),
            readFolder(id: 2),
          ],
        ),
        (FilesPage page) async {
          await page.tester.runAsync(
            () => page.index.end(
              holds: <KnowledgeSource>[
                folder(
                  name: _longName,
                  approved: true,
                  counts: <KnowledgeCount>[
                    count(1, state: KnowledgeFileState.read),
                    count(12345, state: KnowledgeFileState.locked),
                  ],
                ),
                readFolder(id: 2),
              ],
            ),
          );
          await page.settle();
          final AppLocalizations l10n = AppLocalizations.of(
            page.tester.element(page.field),
          )!;
          await page.tapText(l10n.filesLeftOut(12345));
        },
      ),
      'erasing what was removed': (
        () => _holding(folder(name: _longName)),
        (FilesPage page) async => page.reader.remove(1),
      ),
      'reading': (
        () => _holding(readFolder(name: _longName, waiting: 20)),
        (FilesPage page) async =>
            page.index.tell(handled: 1234, total: 123456, secondsLeft: 7200),
      ),
      'paused, with a folder away': (
        () => _holding(readFolder(name: _longName, waiting: 20)),
        (FilesPage page) async => page.index.tell(
          state: KnowledgeJobState.paused,
          handled: 1234,
          total: 123456,
          missing: <int>[1],
        ),
      ),
      'answered': (
        () => _holding(readFolder()),
        (FilesPage page) async {
          await page.ask('When does the contract of my flat end?');
          <KnowledgeEvent>[
            sourcesEvent(_much),
            pieceEvent(
              'It ends on 31 May 2025 [1], after three months [2, 3].',
            ),
          ].forEach(page.index.answer!.add);
        },
      ),
      'answered after two steps': (
        () => _holding(readFolder()),
        (FilesPage page) async {
          await page.ask('How much was the last electricity bill?');
          <KnowledgeEvent>[
            sourcesEvent(_goneOn),
            pieceEvent('It was 80 euros [1].'),
          ].forEach(page.index.answer!.add);
        },
      ),
      'stopped, with files that are not read': (
        () => _holding(readFolder()),
        (FilesPage page) async {
          await page.ask('How much was the last electricity bill?');
          <KnowledgeEvent>[
            sourcesEvent(_goneOn),
            doneEvent(shown: 0, finish: TextFinishReason.cancelled),
          ].forEach(page.index.answer!.add);
          await page.settle();
          await page.tester.ensureVisible(find.byType(NamedFile).last);
        },
      ),
      'answered with marked lines': (
        () => _holding(readFolder()),
        (FilesPage page) => _answeredWithMarks(page, open: false),
      ),
      'answered with marked lines, and a source opened': (
        () => _holding(readFolder()),
        (FilesPage page) => _answeredWithMarks(page, open: true),
      ),
      'not certain': (
        () => _holding(readFolder()),
        (FilesPage page) async {
          await page.ask('How much was the last electricity bill?');
          <KnowledgeEvent>[
            sourcesEvent(_much),
            pieceEvent('It was 80 euros [1].'),
            doneEvent(
              shown: 5,
              unsure: unsure(
                reason: KnowledgeUnsureReason.otherFits,
                places: <int>[5],
              ),
            ),
          ].forEach(page.index.answer!.add);
          await page.settle();
          final AppLocalizations l10n = AppLocalizations.of(
            page.tester.element(page.field),
          )!;
          await page.tester.ensureVisible(find.text(l10n.filesOthers));
        },
      ),
      'counted without a model': (
        () => _holding(readFolder()),
        (FilesPage page) async {
          await page.ask('How many bills do we have?');
          <KnowledgeEvent>[
            sourcesEvent(
              found(
                places: _much.places,
                steps: <KnowledgeStep>[
                  step(KnowledgeStepKind.count, about: 'bills', files: 5),
                ],
                counted: 5,
              ),
            ),
            pieceEvent('5 files fit: a.pdf [1], b.pdf [2] and 3 more.'),
            doneEvent(cited: <int>[1, 2], shown: 5),
          ].forEach(page.index.answer!.add);
        },
      ),
      'found without a model': (
        () => _holding(readFolder()),
        (FilesPage page) async {
          await page.ask('How much was the last electricity bill?');
          <KnowledgeEvent>[
            sourcesEvent(_goneOn),
            failedEvent(refusal(KnowledgeFailureKind.notThisComputer)),
          ].forEach(page.index.answer!.add);
        },
      ),
      'no model yet': (() => _holding(readFolder()), null),
      'failed, with a doubt and a switch': (
        () =>
            _holding(
                readFolder(
                  name: _longName,
                  waiting: 20,
                  doubt: const KnowledgeDoubt(
                    kind: KnowledgeDoubtKind.manyMissing,
                    missing: 80000,
                    known: 100000,
                  ),
                ),
              )
              ..offered = const KnowledgeMeaningModel(
                baseUrl: 'http://127.0.0.1:11434',
                model: 'bge-m3',
              )
              ..refuses['read'] = refusal(KnowledgeFailureKind.diskFull),
        null,
      ),
      'the folders': (
        () =>
            _holding(readFolder(name: _longName))
              ..notRead = <KnowledgeUnread>[
                for (final KnowledgeUnreadReason reason
                    in KnowledgeUnreadReason.values)
                  KnowledgeUnread(
                    reason: reason,
                    kind: KnowledgeFileKind.pdf,
                    files: 12345,
                    bytes: BigInt.one,
                  ),
              ],
        (FilesPage page) async {
          final AppLocalizations l10n = AppLocalizations.of(
            page.tester.element(page.field),
          )!;
          await page.tapText(l10n.filesFolders);
          await page.tapText(l10n.filesUnread);
        },
      ),
    };

void main() {
  for (final MapEntry(key: state, value: (index, happens)) in _states.entries) {
    checkLayout(
      state,
      (WidgetTester tester) => FilesPage(tester, index()),
      happens: happens,
      settings: _modelless.contains(state)
          ? const PlaygroundSettings(kind: PlaygroundSourceKind.local)
          : modelHere,
    );
  }
}
