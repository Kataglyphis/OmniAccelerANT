// The marked lines of an excerpt, as the core counts them and as the page shows them.
@TestOn('vm')
library;

import 'package:flutter/painting.dart' show InlineSpanSemanticsInformation;
import 'package:flutter_test/flutter_test.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/files/marked_text.dart';
import 'package:omni_accelerant/src/rust/api/knowledge.dart';

/// Two units for the picture and one for each umlaut: the price begins at 41 and ends at 68.
const String _fire =
    '🔥 Wärme für drüben\nWartung: jährlich 🗓\nPreis der Wartung: 184,50 €\n';
const KnowledgeMark _price = KnowledgeMark(start: 41, end: 68);

List<String> _marked(MarkedText text) => <String>[
  for (final KnowledgeMark mark in text.marks)
    text.text.substring(mark.start, mark.end),
];

MarkedText _lines(String text, List<String> lines) =>
    MarkedText(text, <KnowledgeMark>[
      for (final String line in lines)
        KnowledgeMark(
          start: text.indexOf(line),
          end: text.indexOf(line) + line.length,
        ),
    ]);

void main() {
  test('a mark stands on its line behind pictures and umlauts', () {
    final MarkedText text = MarkedText(_fire, <KnowledgeMark>[_price]);
    const List<String> price = <String>['Preis der Wartung: 184,50 €'];
    expect(_marked(text), price);
    expect(_marked(text.onOneLine()), price);
    for (final int lead in <int>[0, 20, 40, 80]) {
      expect(_marked(text.onOneLine().around(lead: lead)), price);
    }
    expect(_marked(text.below('Größe 🏠')), price);
  });

  test('on one line a mark over two rows is still the same words', () {
    final MarkedText text = _lines('A  \n\n  B:\n 1 €\n\nC', <String>[
      'B:\n 1 €',
    ]);
    final MarkedText line = text.onOneLine();
    expect(line.text, 'A B: 1 € C');
    expect(_marked(line), <String>['B: 1 €']);
  });

  test('before a mark stand as many whole words as may, or none', () {
    MarkedText around(String text, List<String> lines, int lead) =>
        _lines(text, lines).around(lead: lead);
    const String text = 'one 🏠🏠🏠 two A three four B five';
    for (final (int lead, String shown) in <(int, String)>[
      (0, '… A … B five'),
      (3, '… A … B five'),
      (5, '… two A … four B five'),
      // It begins in the middle of a picture.
      (6, '… two A … four B five'),
      (12, '… 🏠🏠🏠 two A three four B five'),
      (99, text),
    ]) {
      final MarkedText marked = around(text, <String>['A', 'B'], lead);
      expect(marked.text, shown, reason: '$lead');
      expect(_marked(marked), <String>['A', 'B'], reason: '$lead');
    }
    expect(around('A two', <String>['A'], 0).text, 'A two');
  });

  test('a mark that does not fit the text is no reason to break', () {
    final MarkedText text = MarkedText('Grüße', const <KnowledgeMark>[
      KnowledgeMark(start: -1, end: 2),
      KnowledgeMark(start: 1, end: 3),
      KnowledgeMark(start: 2, end: 4),
      KnowledgeMark(start: 4, end: 4),
      KnowledgeMark(start: 4, end: 9),
    ]);
    expect(_marked(text), <String>['rü']);
  });

  test('a screen reader hears the words around a mark, the eye does not', () {
    final MarkedText text = MarkedText(_fire, <KnowledgeMark>[_price]);
    final List<InlineSpanSemanticsInformation> parts = text
        .span((String line) => 'Marked: $line.')
        .getSemanticsInformation();
    expect(parts.map((part) => part.text).join(), _fire);
    expect(parts.map((part) => part.semanticsLabel).nonNulls, <String>[
      'Marked: Preis der Wartung: 184,50 €.',
    ]);
  });
}
