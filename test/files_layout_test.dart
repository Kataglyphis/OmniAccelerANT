// Every state of the Files mode fits, reads and has names for a screen reader: phone and desktop, light and dark, in all
// three languages.
@TestOn('vm')
library;

import 'package:anthology_test_support/app_contracts.dart' show appGuidelines;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/rust/api/knowledge.dart';

import 'support/fake_knowledge.dart';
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
            counts: <KnowledgeCount>[
              for (final KnowledgeFileKind kind in KnowledgeFileKind.values)
                count(
                  12345,
                  kind: kind,
                  bytes: 45600000000,
                  state: switch (kind) {
                    KnowledgeFileKind.photo ||
                    KnowledgeFileKind.sound ||
                    KnowledgeFileKind.film => KnowledgeFileState.later,
                    KnowledgeFileKind.other => KnowledgeFileState.unsupported,
                    _ => KnowledgeFileState.waiting,
                  },
                ),
            ],
          ),
        )..free = 3000000000,
        null,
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
    for (final (Size size, double scale) in const <(Size, double)>[
      (Size(360, 5000), 1),
      (Size(360, 12000), 2),
      (Size(1280, 5000), 1),
      (Size(1280, 9000), 2),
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
            final FilesPage page = FilesPage(tester, index());
            await page.open(
              size: size,
              locale: language,
              brightness: brightness,
            );
            await happens?.call(page);
            await page.settle();
            expect(tester.takeException(), isNull, reason: here);
            for (final AccessibilityGuideline rule in appGuidelines) {
              await expectLater(tester, meetsGuideline(rule), reason: here);
            }
            await tester.pumpWidget(const SizedBox());
          }
        }
        semantics.dispose();
      });
    }
  }
}
