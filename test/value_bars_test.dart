import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/ProfilingPage/value_bars.dart';

/// Enlarges small text only, as Android has done since version 14.
class _SmallTextGrows extends TextScaler {
  const _SmallTextGrows();

  @override
  double scale(double fontSize) => fontSize < 30 ? fontSize * 1.5 : fontSize;

  @override
  double get textScaleFactor => 1.5;
}

Future<void> _pump(
  WidgetTester tester,
  List<ValueBar> bars, {
  double width = 296,
  TextScaler textScaler = TextScaler.noScaling,
}) => tester.pumpWidget(
  MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(textScaler: textScaler),
      child: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: width,
            child: ValueBars(
              bars: bars,
              color: Colors.blue,
              format: (double value) => '${value.round()} ms',
            ),
          ),
        ),
      ),
    ),
  ),
);

void main() {
  const List<ValueBar> model = <ValueBar>[
    ValueBar('Run the model', 15, note: '55.6 %', detail: ''),
  ];

  testWidgets('the longest bar fills the width, and nothing draws none', (
    WidgetTester tester,
  ) async {
    await _pump(tester, const <ValueBar>[
      ValueBar('long', 1000, detail: ''),
      ValueBar('short', 0.001, detail: ''),
      ValueBar('none', 0, detail: ''),
    ]);
    expect(
      tester
          .widgetList<Container>(find.byType(Container))
          .map((Container bar) => bar.constraints!.maxWidth),
      <double>[296, 2, 0],
    );
  });

  for (final (String size, TextScaler scaler) in <(String, TextScaler)>[
    ('normal text', TextScaler.noScaling),
    ('text that Android enlarges', const _SmallTextGrows()),
    ('text twice as large', const TextScaler.linear(2)),
  ]) {
    testWidgets('a phone has room for the names with $size', (
      WidgetTester tester,
    ) async {
      await _pump(tester, model, textScaler: scaler);
      final Finder name = find.text('Run the model');
      expect(tester.getSize(name).width, greaterThan(100));
      expect(
        tester.getSize(name).height,
        lessThan(2 * scaler.scale(14) * 1.5),
        reason: 'at most two lines in the wide font of a test',
      );
      expect(
        tester.getSize(find.text('15 ms')).height,
        lessThan(2 * scaler.scale(14)),
        reason: 'the value and its unit stay on one line',
      );
    });
  }
}
