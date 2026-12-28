import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/group_header.dart';

/// What stands in the size of a page's heading, or larger, on the page on screen.
List<String> headingsOnScreen(WidgetTester tester) {
  final BuildContext context = tester.element(find.byType(Scaffold).first);
  final double size = Theme.of(context).textTheme.headlineSmall!.fontSize!;
  return <String>[
    for (final Text text in tester.widgetList<Text>(find.byType(Text)))
      if ((text.style?.fontSize ?? 0) >= size)
        text.data ?? text.textSpan!.toPlainText(),
  ];
}

/// The switch over the camera's or the assistant's pages, by its key.
Finder modeSwitch(String key) => find.byKey(ValueKey<String>(key));

/// The words on the switch [key], in its order.
List<String> modesOffered(WidgetTester tester, String key) => <String>[
  for (final Text word in tester.widgetList<Text>(
    find.descendant(of: modeSwitch(key), matching: find.byType(Text)),
  ))
    word.data!,
];

/// The word that is chosen on the switch [key].
String chosenMode(WidgetTester tester, String key) {
  final shown = tester.widget<SegmentedButton<PageMode>>(modeSwitch(key));
  final int index = shown.segments.indexWhere(
    (segment) => shown.selected.contains(segment.value),
  );
  return modesOffered(tester, key)[index];
}

/// Each word on the switch [key] stands on one line; a segment too narrow for a word breaks it.
void expectWordsOnOneLine(WidgetTester tester, String key) {
  for (final String word in modesOffered(tester, key)) {
    final RenderParagraph paragraph = tester.renderObject<RenderParagraph>(
      find.descendant(
        of: modeSwitch(key),
        matching: find.text(word, findRichText: true).last,
      ),
    );
    final Set<double> lines = <double>{
      for (final TextBox box in paragraph.getBoxesForSelection(
        TextSelection(baseOffset: 0, extentOffset: word.length),
      ))
        box.top,
    };
    expect(lines, hasLength(1), reason: '$word is broken over lines');
  }
}
