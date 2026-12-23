import 'dart:math' as math;
import 'dart:ui' show PointerDeviceKind;

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/ProfilingPage/profiling_chart_painter.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/profiling/profiling_figures.dart';

/// One line of a [ProfilingChart].
@immutable
class ChartSeries {
  const ChartSeries({
    required this.label,
    required this.color,
    required this.points,
  });

  final String label;
  final Color color;

  /// Oldest first.
  final List<TimedValue> points;
}

/// Lines over the seconds of a recording, with an optional dashed limit. The line above the plot reads out what the
/// mouse or a finger points at, and each line's highest value while nothing does.
class ProfilingChart extends StatefulWidget {
  const ProfilingChart({
    super.key,
    required this.series,
    required this.seconds,
    required this.format,
    this.answers = const <(double, double)>[],
    this.limit,
    this.limitLabel,
    this.cut = false,
  });

  final List<ChartSeries> series;

  /// How long the recording is. All its charts show the whole of it, so that one place is the same moment in each.
  final double seconds;

  /// Words a value for the axis and the readout.
  final String Function(double value) format;

  /// When the language model answered, within those seconds; shaded, as it takes much of the machine.
  final List<(double, double)> answers;
  final double? limit;
  final String? limitLabel;

  /// Whether a few far higher values leave the chart at its top instead of flattening all others.
  final bool cut;

  @override
  State<ProfilingChart> createState() => _ProfilingChartState();
}

class _ProfilingChartState extends State<ProfilingChart> {
  /// Room for the value axis at the normal text size, up to one like `10,000 MiB`; one width keeps the charts aligned.
  static const double _gutter = 68;
  static const double _height = 196;

  double? _pointer;

  void _point(double? x) {
    if (x != _pointer) setState(() => _pointer = x);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final ThemeData theme = Theme.of(context);
    // Larger labels than that would leave a phone no plot.
    final TextScaler scaler = MediaQuery.textScalerOf(context)
        .clamp(maxScaleFactor: 1.5);
    final double growth = scaler.scale(11) / 11;
    final double gutter = _gutter * growth;
    final Color shade = theme.colorScheme.onSurfaceVariant.withValues(
      alpha: 0.16,
    );
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints box) {
        final double plot = math.max(box.maxWidth - gutter, 2);
        final int slices = plot ~/ 2;
        final List<List<TimedValue?>> lines = <List<TimedValue?>>[
          for (final ChartSeries series in widget.series)
            slicePeaks(series.points, seconds: widget.seconds, slices: slices),
        ];
        final int? slice = switch (_pointer) {
          final double at => nearestSlice(
            lines,
            ((at - gutter) / plot * slices).floor(),
          ),
          null => null,
        };
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 4,
          children: <Widget>[
            Wrap(
              spacing: 16,
              runSpacing: 4,
              children: <Widget>[
                for (final ChartSeries series in widget.series)
                  _Key(mark: _line(series.color), text: series.label),
                if (widget.limitLabel case final String label)
                  _Key(
                    mark: _dashes(theme.colorScheme.onSurfaceVariant),
                    text: label,
                  ),
                if (widget.answers.isNotEmpty)
                  _Key(
                    mark: Container(width: 12, height: 12, color: shade),
                    text: l10n.profilingAnswer,
                  ),
              ],
            ),
            _readout(l10n, lines, slice),
            _pointed(
              CustomPaint(
                size: Size(double.infinity, _height * growth),
                painter: ChartPainter(
                  lines: lines,
                  colors: <Color>[
                    for (final ChartSeries series in widget.series)
                      series.color,
                  ],
                  seconds: widget.seconds,
                  answers: widget.answers,
                  slice: slice,
                  limit: widget.limit,
                  cut: widget.cut,
                  value: widget.format,
                  moment: _moment(l10n, '#,##0.#'),
                  gutter: gutter,
                  scaler: scaler,
                  shade: shade,
                  grid: theme.colorScheme.outlineVariant,
                  axis: theme.colorScheme.outline,
                  surface: theme.colorScheme.surfaceContainerLow,
                  text: theme.textTheme.labelSmall!.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  direction: Directionality.of(context),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  /// The mouse reads [plot] wherever it is, a finger where it taps or draws sideways; a swipe scrolls the page.
  Widget _pointed(Widget plot) => TapRegion(
    onTapOutside: (_) => _point(null),
    child: GestureDetector(
      supportedDevices: const <PointerDeviceKind>{
        PointerDeviceKind.touch,
        PointerDeviceKind.stylus,
      },
      excludeFromSemantics: true,
      onTapUp: (TapUpDetails touch) => _point(touch.localPosition.dx),
      onHorizontalDragUpdate: (DragUpdateDetails touch) =>
          _point(touch.localPosition.dx),
      child: MouseRegion(
        onHover: (PointerEvent mouse) => _point(mouse.localPosition.dx),
        onExit: (_) => _point(null),
        child: plot,
      ),
    ),
  );

  static String Function(double at) _moment(
    AppLocalizations l10n,
    String pattern,
  ) {
    final NumberFormat number = NumberFormat(pattern, l10n.localeName);
    return (double at) => '${number.format(at)} s';
  }

  /// One line whatever it says, so that the plot does not move under the finger.
  Widget _readout(
    AppLocalizations l10n,
    List<List<TimedValue?>> lines,
    int? slice,
  ) {
    final List<TimedValue?> told = <TimedValue?>[
      for (final List<TimedValue?> line in lines)
        slice == null ? highest(line) : line[slice],
    ];
    final double? at = slice == null ? null : told.nonNulls.first.at;
    final TextStyle style = Theme.of(context).textTheme.labelMedium!;
    return SizedBox(
      height: MediaQuery.textScalerOf(context).scale(style.fontSize!) * 1.4,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: Row(
          spacing: 12,
          children: <Widget>[
            _Key(
              text: at == null
                  ? l10n.profilingPeak
                  : l10n.profilingAt(_moment(l10n, '#,##0.0')(at)),
            ),
            for (final (int i, TimedValue? value) in told.indexed)
              if (value != null)
                Semantics(
                  label: widget.series[i].label,
                  child: _Key(
                    mark: _line(widget.series[i].color),
                    text: widget.format(value.value),
                  ),
                ),
          ],
        ),
      ),
    );
  }

  static Widget _line(Color color) =>
      Container(width: 12, height: 3, color: color);

  static Widget _dashes(Color color) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 3,
    children: <Widget>[
      for (int i = 0; i < 2; i++) Container(width: 6, height: 2, color: color),
    ],
  );
}

/// What a mark of the chart stands for; the colour is in the mark, and the text keeps the theme's ink.
class _Key extends StatelessWidget {
  const _Key({this.mark, required this.text});

  final Widget? mark;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 6,
    children: <Widget>[
      ?mark,
      Flexible(
        child: Text(text, style: Theme.of(context).textTheme.labelMedium),
      ),
    ],
  );
}
