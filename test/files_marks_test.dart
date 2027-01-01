// Under an answer: the marked line it comes from, and what the page says when the answer is not certain.
@TestOn('vm')
library;

import 'package:anthology/Testing/real_fonts.dart';
import 'package:anthology/Theme/kataglyphis_theme.dart';
import 'package:anthology/Widgets/Status/status_widgets.dart';
import 'package:anthology/app_shell.dart' show kAppShellFontFamily;
import 'package:anthology/constants.dart';
import 'package:flutter/rendering.dart' show RenderParagraph, SemanticsNode;
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/files/marked_text.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/files/source_tile.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/rust/api/knowledge.dart';

import 'support/fake_knowledge.dart';
import 'support/files_page.dart';

const String _sum = 'Summe: 1.176,00 €';
final String _rows = <String>[
  for (int row = 1; row <= 40; row++) 'Größe $row 🏠 für drüben',
].join('\n');

/// The sum stands far below the first rows, behind pictures and umlauts.
final String _bill = '🛢️ Heizöl für Grünweg 5\n$_rows\n$_sum\nÖl-Brückner';

/// Why the words of the model are gone.
const String _notRead =
    'The model had named something that is in none of the passages it read.';

Finder _tile(int id) => find.byWidgetPredicate(
  (Widget w) => w is SourceTile && w.place.file.id == id,
);

Finder _in(int id, String words) =>
    find.descendant(of: _tile(id), matching: find.text(words));

/// The text of the tile of file [id] with its marks.
RenderMarker _marker(WidgetTester tester, int id) => tester
    .renderObjectList(
      find.descendant(
        of: _tile(id),
        matching: find.byWidgetPredicate((Widget w) => w is RenderObjectWidget),
      ),
    )
    .whereType<RenderMarker>()
    .single;

/// Where the first marked line of file [id] is on the screen.
Rect _mark(WidgetTester tester, int id) {
  final RenderMarker marker = _marker(tester, id);
  return marker.firstMark!.shift(marker.localToGlobal(Offset.zero));
}

/// The words that the first mark of file [id] covers on the screen.
String _covered(WidgetTester tester, int id) {
  final RenderParagraph text = _marker(tester, id).child! as RenderParagraph;
  final Rect mark = _marker(tester, id).firstMark!;
  return text.text
      .toPlainText(includeSemanticsLabels: false)
      .substring(
        text.getPositionForOffset(mark.topLeft + const Offset(1, 4)).offset,
        text.getPositionForOffset(mark.bottomRight - const Offset(1, 4)).offset,
      );
}

/// The part of the screen that the conversation scrolls in.
Rect _room(WidgetTester tester) => tester.getRect(
  find.byWidget(
    Scrollable.of(tester.element(find.byType(SourceTile).first)).widget,
  ),
);

double _top(WidgetTester tester, int id) => tester.getTopLeft(_tile(id)).dy;

Future<FilesPage> _asked(
  WidgetTester tester,
  List<KnowledgePlace> places, {
  Size size = const Size(1000, 1600),
  String says = 'Es waren 1176 Euro [1].',
  Locale locale = const Locale('en'),
}) async {
  final FilesPage page = FilesPage(
    tester,
    FakeKnowledge(begun: true, holds: <KnowledgeSource>[readFolder()]),
  );
  await page.open(size: size, locale: locale);
  await page.ask('What did the oil cost?');
  await page.say(<KnowledgeEvent>[
    sourcesEvent(found(places: places)),
    pieceEvent(says),
  ]);
  return page;
}

KnowledgeEvent _marked(int number, String excerpt, List<String> lines) =>
    doneEvent(
      shown: 9,
      evidence: <KnowledgeEvidence>[evidence(number, excerpt, lines)],
    );

void main() {
  group('the line behind an answer', () {
    final List<KnowledgePlace> bills = <KnowledgePlace>[
      place(1, path: 'oil.pdf', excerpt: _bill),
      place(2, path: 'old.pdf', excerpt: 'Summe: 900,00 €'),
    ];

    for (final double width in <double>[360, 1264]) {
      testWidgets('is there at once when the answer ends, $width px wide', (
        tester,
      ) async {
        final FilesPage page = await _asked(
          tester,
          bills,
          size: Size(width, 1600),
        );
        final double height = tester.getSize(_tile(1)).height;
        const String compare = 'Compare the answer with what is marked below.';
        expect(_marker(tester, 1).firstMark, isNull);
        expect(find.text(compare), findsNothing);
        await page.say(<KnowledgeEvent>[
          _marked(1, _bill, <String>[_sum]),
        ]);
        // The tile is still closed, and the line stood far below its three lines.
        expect(_in(1, 'Show more'), findsOneWidget);
        expect(_covered(tester, 1), _sum);
        expect(
          tester.getRect(_tile(1)).contains(_mark(tester, 1).center),
          isTrue,
        );
        expect(tester.getSize(_tile(1)).height, height);
        expect(find.text(compare), findsOneWidget);
        expect(_marker(tester, 2).firstMark, isNull, reason: 'none is sure');
      });
    }

    testWidgets('has a ground and a line under it, and reads in any colour', (
      tester,
    ) async {
      final FilesPage page = await _asked(tester, bills);
      await page.say(<KnowledgeEvent>[
        _marked(1, _bill, <String>[_sum]),
      ]);
      final ColorScheme scheme = Theme.of(tester.element(_tile(1))).colorScheme;
      final Rect mark = _marker(tester, 1).firstMark!;
      expect(
        _marker(tester, 1),
        paints
          ..rect(rect: mark, color: markGround(scheme))
          ..rect(
            rect: Rect.fromLTRB(
              mark.left,
              mark.bottom - 2,
              mark.right,
              mark.bottom,
            ),
            color: scheme.secondary,
          )
          ..paragraph(),
      );
      double contrast(Color one, Color other) {
        final List<double> light = <double>[
          one.computeLuminance() + 0.05,
          other.computeLuminance() + 0.05,
        ]..sort();
        return light.last / light.first;
      }

      for (final ColorSeed seed in ColorSeed.values) {
        for (final Brightness brightness in Brightness.values) {
          final ColorScheme scheme = kataglyphisTheme(
            brightness,
            seed.color,
            kAppShellFontFamily,
          ).colorScheme;
          final Color ground = markGround(scheme);
          final String reason = '${seed.label}, ${brightness.name}';
          // WCAG 2.2 asks for 4.5 of letters and for 3 of a sign that carries a meaning.
          expect(
            contrast(scheme.onSurface, ground),
            greaterThan(4.5),
            reason: reason,
          );
          for (final Color beside in <Color>[
            ground,
            scheme.surfaceContainerHigh,
          ]) {
            expect(
              contrast(scheme.secondary, beside),
              greaterThan(3),
              reason: reason,
            );
          }
        }
      }
    });

    for (final (String language, String said) in <(String, String)>[
      ('en', 'Marked: $_sum – end of the mark.'),
      ('de', 'Markiert: $_sum – Ende der Markierung.'),
      ('fr', 'Marqué : $_sum – fin du passage marqué.'),
    ]) {
      testWidgets('is told to a screen reader in $language', (tester) async {
        final SemanticsHandle semantics = tester.ensureSemantics();
        final FilesPage page = await _asked(
          tester,
          bills,
          locale: Locale(language),
        );
        final AppLocalizations l10n = AppLocalizations.of(
          tester.element(_tile(1)),
        )!;
        await page.say(<KnowledgeEvent>[
          _marked(1, _bill, <String>[_sum]),
        ]);
        Iterable<String> heard() => find.semantics
            .byPredicate((node) => node.label.contains(said))
            .evaluate()
            .map((node) => node.label);
        expect(heard(), hasLength(1));
        await page.tap(_in(1, l10n.filesMore));
        expect(heard().single, contains('Größe 40'));
        semantics.dispose();
      });
    }

    testWidgets('is in view when its source is opened, in a low list too', (
      tester,
    ) async {
      final FilesPage page = await _asked(
        tester,
        bills,
        size: const Size(1000, 600),
      );
      await page.say(<KnowledgeEvent>[
        _marked(1, _bill, <String>[_sum]),
      ]);
      void inView(String reason) {
        final Rect mark = _mark(tester, 1), room = _room(tester);
        expect(_covered(tester, 1), _sum, reason: reason);
        expect(mark.top, greaterThanOrEqualTo(room.top), reason: reason);
        expect(mark.bottom, lessThanOrEqualTo(room.bottom), reason: reason);
      }

      // The keyboard alone gets there.
      final Finder more = _in(1, 'Show more');
      for (
        int i = 0;
        i < 40 && !Focus.of(tester.element(more)).hasPrimaryFocus;
        i++
      ) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await page.settle();
      expect(_in(1, 'Show less'), findsOneWidget);
      inView('opened with the keyboard');
      expect(
        tester.getSize(_tile(1)).height,
        greaterThan(_room(tester).height),
        reason: 'or the line would be in view anyway',
      );
      for (final String time in <String>['first', 'second']) {
        Scrollable.of(tester.element(_tile(1))).position.jumpTo(0);
        await page.settle();
        await tester.tapOnText(find.textRange.ofSubstring('[1]').first);
        await page.settle();
        inView('$time tap on the number');
      }
    });

    testWidgets('has the room it needs in large text, but not the whole page', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      const String row = 'Bezahlt am 12. November 2025 mit Karte: 1.176,00 €';
      final String endless = 'ohne Ende und Punkt ' * 40;
      final FilesPage page = await _asked(tester, <KnowledgePlace>[
        place(1, excerpt: '$_rows\n$row\nEnde'),
        place(2, excerpt: endless),
      ], size: const Size(360, 1600));
      final double three = _marker(tester, 1).size.height;
      await page.say(<KnowledgeEvent>[
        doneEvent(
          evidence: <KnowledgeEvidence>[
            evidence(1, '$_rows\n$row\nEnde', <String>[row]),
            evidence(2, endless, <String>[endless]),
          ],
        ),
      ]);
      expect(_covered(tester, 1), contains(row));
      expect(_marker(tester, 1).size.height, greaterThan(three));
      expect(
        _marker(tester, 2).size.height,
        moreOrLessEquals(three / 3 * 8, epsilon: 1),
      );
    });

    testWidgets('is in view in bold letters too, which are wider', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(boldText: true);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await tester.runAsync(loadAnthologyFonts);
      double? whole;
      for (int words = 20; words < 60; words++) {
        final String before = 'Öl ' * words;
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: DefaultTextStyle(
              style: const TextStyle(
                fontFamily: 'packages/anthology/Roboto',
                fontSize: 14,
              ),
              child: Align(
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: 320,
                  child: MarkedExcerpt(
                    MarkedText('$before$_sum Danke', <KnowledgeMark>[
                      KnowledgeMark(
                        start: before.length,
                        end: before.length + _sum.length,
                      ),
                    ]),
                    whole: false,
                  ),
                ),
              ),
            ),
          ),
        );
        final Rect mark = tester.allRenderObjects
            .whereType<RenderMarker>()
            .single
            .firstMark!;
        // Over two lines its width says nothing; on one, three dots in place of its end are wider or narrower.
        if (mark.height > 20) continue;
        expect(
          mark.width,
          moreOrLessEquals(whole ??= mark.width, epsilon: 0.5),
          reason: '$words words before it',
        );
      }
    });

    testWidgets('stands in the source that has its number in the last list', (
      tester,
    ) async {
      final KnowledgePlace oil = place(1, path: 'oil.pdf', excerpt: _bill);
      final KnowledgePlace old = place(
        2,
        path: 'old.pdf',
        excerpt: 'Summe: 900,00 €',
      );
      final FilesPage page = await _asked(tester, <KnowledgePlace>[oil, old]);
      await page.say(<KnowledgeEvent>[
        sourcesEvent(found(places: <KnowledgePlace>[old, oil])),
        _marked(2, _bill, <String>[_sum]),
      ]);
      expect(tester.widget<SourceTile>(_tile(1)).number, 2);
      expect(_covered(tester, 1), _sum);
      expect(_marker(tester, 2).firstMark, isNull);
    });

    testWidgets('stands in a text that is short, but not at this size', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      const String note =
          'Die Lieferung kam, wie besprochen, am Vormittag. Bezahlt: 1176 Euro.';
      final FilesPage page = await _asked(tester, <KnowledgePlace>[
        place(1, excerpt: note),
      ], size: const Size(360, 1600));
      await page.say(<KnowledgeEvent>[
        _marked(1, note, <String>['Bezahlt: 1176 Euro.']),
      ]);
      expect(_covered(tester, 1), 'Bezahlt: 1176 Euro.');
      await page.tap(_in(1, 'Show more'));
      expect(_in(1, 'Show less'), findsOneWidget);
    });
  });

  group('what comes when the answer ends', () {
    final List<int> ids = <int>[for (int id = 1; id < 20; id++) id];
    final List<KnowledgePlace> many = <KnowledgePlace>[
      for (final int id in ids)
        place(id, path: '$id.pdf', excerpt: '$id\n$_bill'),
    ];
    final KnowledgeEvent marks = doneEvent(
      shown: 9,
      evidence: <KnowledgeEvidence>[
        for (final int id in ids)
          evidence(id, '$id\n$_bill', <String>['Größe 20 🏠 für drüben', _sum]),
      ],
    );
    final KnowledgeEvent doubt = doneEvent(
      shown: 9,
      unsure: unsure(places: <int>[18, 19, 17]),
    );
    final String long = 'Es waren 1176 Euro [1]. ' * 30;

    for (final (String what, KnowledgeEvent end) in <(String, KnowledgeEvent)>[
      ('the marks', marks),
      ('a doubt', doubt),
    ]) {
      testWidgets('$what leave the opened source in its place', (tester) async {
        final FilesPage page = await _asked(tester, many, says: long);
        await page.tap(_in(4, 'Show more'));
        final double opened = _top(tester, 4);
        await page.say(<KnowledgeEvent>[end]);
        expect(_top(tester, 4), moreOrLessEquals(opened, epsilon: 1));
        expect(_in(4, 'Show less'), findsOneWidget);
      });

      testWidgets('$what leave the source that is looked at in its place', (
        tester,
      ) async {
        final FilesPage page = await _asked(tester, many, says: long);
        final ScrollPosition list = Scrollable.of(tester.element(_tile(1)))
            .position;
        await list.moveTo(list.pixels + _top(tester, 5) - _room(tester).top);
        await page.settle();
        final double before = _top(tester, 5);
        expect(before, moreOrLessEquals(_room(tester).top, epsilon: 1));
        await page.say(<KnowledgeEvent>[end]);
        expect(_top(tester, 5), moreOrLessEquals(before, epsilon: 1));
      });

      testWidgets('$what leave the words of the answer in their place', (
        tester,
      ) async {
        final FilesPage page = await _asked(tester, many, says: long);
        final Finder question = find.text('What did the oil cost?');
        final ScrollPosition list = Scrollable.of(tester.element(_tile(1)))
            .position;
        // By hand, so the page does not keep the question at the top any more.
        await list.moveTo(list.pixels + 30);
        await page.settle();
        final double before = tester.getTopLeft(question).dy;
        await page.say(<KnowledgeEvent>[end]);
        expect(
          tester.getTopLeft(question).dy,
          moreOrLessEquals(before, epsilon: 1),
        );
      });
    }

    testWidgets('a doubt is seen by whoever reads the end of a long answer', (
      tester,
    ) async {
      final FilesPage page = await _asked(
        tester,
        many,
        size: const Size(360, 900),
        says: long * 4,
      );
      final Finder words = find.textContaining('1176', findRichText: true);
      final ScrollPosition list = Scrollable.of(tester.element(_tile(1)))
          .position;
      // The last lines of the answer are in the middle of the page.
      await list.moveTo(
        list.pixels +
            tester.getBottomLeft(words.last).dy -
            _room(tester).center.dy,
      );
      await page.settle();
      await page.say(<KnowledgeEvent>[
        doneEvent(
          cited: <int>[],
          shown: 9,
          unsure: unsure(
            places: <int>[18, 19, 17],
            text: 'I did not find this for certain in your files.',
          ),
        ),
      ]);
      final Rect told = tester.getRect(
        find.textContaining('not find this for certain', findRichText: true),
      );
      expect(told.top, greaterThanOrEqualTo(_room(tester).top - 1));
      expect(told.bottom, lessThanOrEqualTo(_room(tester).bottom + 1));
    });

    testWidgets('leaves the text that is read there, with the line below it', (
      tester,
    ) async {
      const String first = 'Öl für drüben\nErste Seite des Vertrags';
      final String other = '… 🏠 $_rows\n$_sum';
      final FilesPage page = await _asked(tester, <KnowledgePlace>[
        place(1, excerpt: '$first\n$_rows'),
      ]);
      await page.tap(_in(1, 'Show more'));
      await page.say(<KnowledgeEvent>[
        _marked(1, other, <String>[_sum]),
      ]);
      String shown() => (_marker(tester, 1).child! as RenderParagraph).text
          .toPlainText(includeSemanticsLabels: false);
      expect(shown(), '$first\n$_rows\n\n$other');
      expect(_covered(tester, 1), _sum);
      // Opened anew, it is the part with the line alone.
      await page.tap(_in(1, 'Show less'));
      await page.tap(_in(1, 'Show more'));
      expect(shown(), other);
    });
  });

  group('an answer that is not certain', () {
    final List<KnowledgePlace> five = <KnowledgePlace>[
      for (int id = 1; id < 6; id++) place(id, path: '$id.pdf'),
    ];
    const String told =
        'I did not find this for certain in your files.\nThese fit best: 4.pdf [4], 2.pdf [2].';

    testWidgets('says so and shows the files that fit best', (tester) async {
      final FilesPage page = await _asked(tester, five);
      expect(find.text('Found in these files'), findsOneWidget);
      await page.say(<KnowledgeEvent>[
        doneEvent(
          cited: <int>[],
          shown: 5,
          unsure: unsure(places: <int>[4, 2], text: told),
        ),
      ]);
      expect(
        find.textContaining('not find this for certain', findRichText: true),
        findsOneWidget,
      );
      expect(
        find.textContaining('1176', findRichText: true),
        findsNothing,
        reason: 'the guess is gone',
      );
      double line(String words) => tester.getTopLeft(find.text(words)).dy;
      final List<double> order = <double>[
        line(_notRead),
        line('Check these files yourself'),
        _top(tester, 4),
        _top(tester, 2),
        line('Other places found'),
        _top(tester, 1),
        _top(tester, 3),
        _top(tester, 5),
      ];
      expect(order, <double>[...order]..sort());
      expect(find.text('Found in these files'), findsNothing);
      expect(find.byType(StatusNotice), findsNothing, reason: 'no error');
      expect(find.byIcon(Icons.error_outline), findsNothing);
      expect(find.textContaining('names no source'), findsNothing);
      expect(find.textContaining('marked below'), findsNothing);
      await page.tap(_in(4, 'Open'));
      expect(page.index.calls.last, 'show 4');
      // The numbers still lead to their files.
      Scrollable.of(tester.element(_tile(4))).position.jumpTo(0);
      await page.settle();
      await tester.tapOnText(find.textRange.ofSubstring('[2]').first);
      await page.settle();
      expect(tester.widget<SourceTile>(_tile(2)).marked, isTrue);
      expect(tester.widget<SourceTile>(_tile(2)).number, 2);
    });

    testWidgets('tells a screen reader that the words of the model are gone', (
      tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      final FilesPage page = await _asked(tester, five);
      await page.say(<KnowledgeEvent>[
        doneEvent(
          cited: <int>[],
          shown: 5,
          unsure: unsure(places: <int>[4, 2], text: told),
        ),
      ]);
      expect(
        tester.getSemantics(find.text(_notRead)),
        isSemantics(label: _notRead, isLiveRegion: true),
      );
      // It hears the best files first, as the eye sees them.
      final List<String> heard = <String>[
        for (final SemanticsNode node
            in find.semantics
                .byPredicate(
                  (node) => node.label.contains(RegExp(r'^Source \d')),
                )
                .evaluate())
          node.label.split('\n').first,
      ];
      expect(heard, <String>[
        for (final int number in <int>[4, 2, 1, 3, 5]) 'Source $number',
      ]);
      semantics.dispose();
    });

    testWidgets('keeps the words of a model that says so itself', (
      tester,
    ) async {
      final FilesPage page = await _asked(
        tester,
        five.take(2).toList(),
        says: 'The files name no price.',
      );
      await page.say(<KnowledgeEvent>[
        doneEvent(
          cited: <int>[],
          shown: 2,
          unsure: unsure(
            reason: KnowledgeUnsureReason.saysSo,
            places: <int>[1, 2],
            text: 'The files name no price.\nThese fit best: 1.pdf [1].',
          ),
        ),
      ]);
      expect(
        find.textContaining('name no price', findRichText: true),
        findsOneWidget,
      );
      expect(find.textContaining('The model'), findsNothing);
      expect(find.text('Check these files yourself'), findsOneWidget);
      expect(find.text('Other places found'), findsNothing);
      await page.ask('And in 2023?');
      expect(
        page.index.questions.last.before?.answer,
        startsWith('The files name no price.\nThese fit best'),
      );
    });
  });
}
