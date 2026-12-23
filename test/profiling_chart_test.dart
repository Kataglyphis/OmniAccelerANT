import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/ProfilingPage/profiling_chart.dart';
import 'package:omni_accelerant/Pages/ProfilingPage/profiling_chart_painter.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/profiling/profiling_figures.dart';

import 'support/small_text_grows.dart';

const Color _blue = Color(0xFF257DE0);

/// The canvas of a chart over [seconds] with one blue line through [points].
Future<Finder> _paint(
  WidgetTester tester,
  List<TimedValue> points, {
  double seconds = 60,
  double? limit,
  bool cut = false,
  List<(double, double)> answers = const <(double, double)>[],
  TextScaler textScaler = TextScaler.noScaling,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: MediaQuery(
        data: MediaQueryData(textScaler: textScaler),
        child: Scaffold(
          body: SizedBox(
            width: 468,
            child: ProfilingChart(
              series: <ChartSeries>[
                ChartSeries(label: 'frames', color: _blue, points: points),
              ],
              seconds: seconds,
              format: (double value) => '${value.round()} ms',
              limit: limit,
              limitLabel: limit == null ? null : 'budget',
              cut: cut,
              answers: answers,
            ),
          ),
        ),
      ),
    ),
  );
  return find
      .descendant(
        of: find.byType(ProfilingChart),
        matching: find.byType(CustomPaint),
      )
      .last;
}

void main() {
  testWidgets('the axis has room for text that Android enlarges', (
    WidgetTester tester,
  ) async {
    final Finder canvas = await _paint(tester, const <TimedValue>[
      (at: 10, value: 6),
    ], textScaler: const SmallTextGrows());
    expect(
      canvas,
      paints..everything(
        (Symbol method, List<dynamic> arguments) =>
            method != #drawParagraph || (arguments[1] as Offset).dx >= 0,
      ),
      reason: 'no label begins left of the chart',
    );
  });

  test('a slice of time keeps its highest value, and a pause stays empty', () {
    const TimedValue high = (at: 1.9, value: 5);
    const TimedValue last = (at: 8, value: 2);
    expect(
      slicePeaks(
        const <TimedValue>[
          (at: -1, value: 99),
          (at: 0.1, value: 1),
          high,
          last,
          (at: 8.1, value: 99),
        ],
        seconds: 8,
        slices: 4,
      ),
      <TimedValue?>[high, null, null, last],
    );
  });

  test('the pointer reads the slice closest to it that has a value', () {
    const TimedValue any = (at: 0, value: 0);
    const List<List<TimedValue?>> lines = <List<TimedValue?>>[
      <TimedValue?>[null, any, null, null, null],
      <TimedValue?>[null, null, null, null, any],
    ];
    expect(nearestSlice(lines, -3), 1);
    expect(nearestSlice(lines, 2), 1);
    expect(nearestSlice(lines, 3), 4);
    expect(nearestSlice(lines, 99), 4);
    expect(nearestSlice(const <List<TimedValue?>>[], 0), isNull);
    expect(
      nearestSlice(const <List<TimedValue?>>[
        <TimedValue?>[null],
      ], 0),
      isNull,
    );
  });

  test('gridlines step by 1, 2 or 5 times a power of ten', () {
    expect(gridStep(4), 1);
    expect(gridStep(7.9), 2);
    expect(gridStep(16.7), 5);
    expect(gridStep(35), 10);
    expect(gridStep(350), 100);
  });

  test('a few far higher values do not stretch an axis that cuts them', () {
    final List<double> rare = <double>[963, for (int i = 0; i < 99; i++) 4];
    expect(axisTop(rare), 1000);
    expect(axisTop(rare, cut: true), 15);
    expect(axisTop(rare, limit: 16.7, cut: true), 80);
    // A slower device halfway through a recording is no rare value.
    final List<double> often = <double>[
      for (int i = 0; i < 60; i++) 8,
      for (int i = 0; i < 40; i++) 100,
    ];
    expect(axisTop(often, cut: true), 100);
    expect(axisTop(const <double>[], limit: 16.7, cut: true), 20);
    expect(axisTop(const <double>[]), 1);
    expect(axisTop(const <double>[0, 0], cut: true), 1);
  });

  testWidgets('a line ends at a pause, and a value on its own is a dot', (
    WidgetTester tester,
  ) async {
    final Finder canvas = await _paint(tester, const <TimedValue>[
      (at: 10, value: 4),
      (at: 11, value: 6),
      (at: 30, value: 5),
    ]);
    expect(
      canvas,
      paints
        ..path(color: _blue, style: PaintingStyle.stroke)
        ..circle(color: _blue, radius: 3),
    );
    // Two values on one line and one dot; the plot is 400 px wide.
    expect(canvas, paintsExactlyCountTimes(#drawPath, 1));
    expect(canvas, paintsExactlyCountTimes(#drawCircle, 1));
    expect(canvas, paints..circle(x: 68 + 200, radius: 3));
    expect(
      canvas,
      paintsExactlyCountTimes(#drawParagraph, 7),
      reason: 'three values and four moments',
    );
    expect(find.text('frames'), findsOneWidget, reason: 'one line has a name');
  });

  testWidgets('a cut value ends at the top, under an arrow and its figure', (
    WidgetTester tester,
  ) async {
    final List<TimedValue> points = <TimedValue>[
      for (int i = 0; i < 60; i++) (at: i.toDouble(), value: i == 30 ? 963 : 4),
    ];
    final Finder cut = await _paint(tester, points, limit: 16, cut: true);
    expect(
      cut,
      paints
        ..path(color: _blue, style: PaintingStyle.stroke)
        ..path(color: _blue, style: PaintingStyle.fill),
    );
    expect(cut, paintsExactlyCountTimes(#drawPath, 2));
    expect(
      cut,
      paintsExactlyCountTimes(#drawParagraph, 9),
      reason: 'four values, four moments and the figure at the arrow',
    );
    expect(find.text('963 ms'), findsOneWidget, reason: 'the highest value');
    expect(find.text('budget'), findsOneWidget);
    final Finder whole = await _paint(tester, points, limit: 16);
    expect(whole, paintsExactlyCountTimes(#drawPath, 1));
  });

  testWidgets('an answer of the language model is shaded where it was', (
    WidgetTester tester,
  ) async {
    const List<TimedValue> points = <TimedValue>[(at: 1, value: 1)];
    final Finder canvas = await _paint(
      tester,
      points,
      answers: const <(double, double)>[(0, 15)],
    );
    expect(find.text('The language model answers'), findsOneWidget);
    expect(canvas, paintsExactlyCountTimes(#drawRect, 1));
    final Rect shown = tester.getRect(canvas);
    expect(
      canvas,
      paints..something((Symbol method, List<dynamic> arguments) {
        if (method != #drawRect) return false;
        final Rect shade = arguments.first as Rect;
        expect(shade.left, 68);
        expect(shade.right, moreOrLessEquals(68 + 100));
        expect(shade.bottom, lessThan(shown.height));
        return true;
      }),
    );
    await _paint(tester, points);
    expect(find.text('The language model answers'), findsNothing);
  });
}
