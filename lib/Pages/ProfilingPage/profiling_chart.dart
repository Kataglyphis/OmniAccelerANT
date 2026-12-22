import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// One line of a [ProfilingChart]: a value per sample, oldest first.
@immutable
class ChartSeries {
  const ChartSeries({
    required this.label,
    required this.color,
    required this.values,
  });

  final String label;
  final Color color;
  final List<double> values;
}

/// The largest value of each of at most [buckets] slices, so a long recording keeps its spikes.
List<double> bucketMax(List<double> values, int buckets) {
  if (values.length <= buckets || buckets < 1) return values;
  return <double>[
    for (int i = 0; i < buckets; i++)
      values
          .sublist(
            i * values.length ~/ buckets,
            (i + 1) * values.length ~/ buckets,
          )
          .reduce(math.max),
  ];
}

/// The step between gridlines: 1, 2 or 5 times a power of ten, about four of them up to [top].
double gridStep(double top) {
  final double raw = top / 4;
  final double magnitude = math
      .pow(10, (math.log(raw) / math.ln10).floor())
      .toDouble();
  final double unit = raw / magnitude;
  return magnitude *
      (unit <= 1
          ? 1
          : unit <= 2
          ? 2
          : unit <= 5
          ? 5
          : 10);
}

/// Room for the axis labels, up to one like `10,000 MiB`.
const double _gutter = 68;

/// Lines over sample order, with an optional dashed limit and a crosshair under the pointer.
class ProfilingChart extends StatefulWidget {
  const ProfilingChart({
    super.key,
    required this.series,
    required this.axisLabel,
    required this.format,
    this.limit,
    this.limitLabel,
    this.height = 180,
  });

  final List<ChartSeries> series;
  final String axisLabel;

  /// Words a value for the axis, the limit and the pointer's readout.
  final String Function(double value) format;
  final double? limit;
  final String? limitLabel;
  final double height;

  @override
  State<ProfilingChart> createState() => _ProfilingChartState();
}

class _ProfilingChartState extends State<ProfilingChart> {
  double? _pointer;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double plot = math.max(constraints.maxWidth - _gutter, 1);
        final List<List<double>> lines = <List<double>>[
          for (final ChartSeries series in widget.series)
            bucketMax(series.values, plot ~/ 2),
        ];
        final int length = lines.fold(
          0,
          (int most, List<double> line) => math.max(most, line.length),
        );
        final int? index = _pointer == null || length == 0
            ? null
            : (((_pointer! - _gutter) / plot) * (length - 1)).round().clamp(
                0,
                length - 1,
              );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Wrap(
              spacing: 16,
              runSpacing: 4,
              children: <Widget>[
                for (int i = 0; i < widget.series.length; i++)
                  if (widget.series.length > 1 || index != null)
                    _Key(
                      color: widget.series[i].color,
                      text: index == null || index >= lines[i].length
                          ? widget.series[i].label
                          : '${widget.series[i].label}: ${widget.format(lines[i][index])}',
                    ),
              ],
            ),
            const SizedBox(height: 4),
            MouseRegion(
              onHover: (event) =>
                  setState(() => _pointer = event.localPosition.dx),
              onExit: (_) => setState(() => _pointer = null),
              child: SizedBox(
                height: widget.height,
                width: double.infinity,
                child: CustomPaint(
                  painter: _LinePainter(
                    lines: lines,
                    colors: <Color>[
                      for (final ChartSeries series in widget.series)
                        series.color,
                    ],
                    index: index,
                    limit: widget.limit,
                    limitLabel: widget.limitLabel,
                    format: widget.format,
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
            ),
            Text(
              widget.axisLabel,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        );
      },
    );
  }
}

/// A series' colour beside its name, so the text keeps the theme's ink.
class _Key extends StatelessWidget {
  const _Key({required this.color, required this.text});

  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      Container(width: 12, height: 3, color: color),
      const SizedBox(width: 6),
      Flexible(
        child: Text(text, style: Theme.of(context).textTheme.labelMedium),
      ),
    ],
  );
}

class _LinePainter extends CustomPainter {
  _LinePainter({
    required this.lines,
    required this.colors,
    required this.index,
    required this.limit,
    required this.limitLabel,
    required this.format,
    required this.grid,
    required this.axis,
    required this.surface,
    required this.text,
    required this.direction,
  });

  final List<List<double>> lines;
  final List<Color> colors;
  final int? index;
  final double? limit;
  final String? limitLabel;
  final String Function(double value) format;
  final Color grid;
  final Color axis;
  final Color surface;
  final TextStyle text;
  final TextDirection direction;

  @override
  void paint(Canvas canvas, Size size) {
    final double? limit = this.limit;
    final double top = <double>[
      for (final List<double> line in lines) ...line,
      limit ?? 0,
      1,
    ].reduce(math.max);
    final double step = gridStep(top);
    final double axisTop = step * (top / step).ceil();
    final double labelHeight = text.fontSize! + 4;
    final Rect plot = Rect.fromLTRB(
      _gutter,
      labelHeight,
      size.width,
      size.height - 2,
    );
    double y(double value) => plot.bottom - value / axisTop * plot.height;
    final int length = lines.fold(
      0,
      (int most, List<double> line) => math.max(most, line.length),
    );
    double x(int i) =>
        length < 2 ? plot.left : plot.left + i * plot.width / (length - 1);

    for (int k = 1; k * step <= axisTop; k++) {
      canvas.drawLine(
        Offset(plot.left, y(k * step)),
        Offset(plot.right, y(k * step)),
        Paint()..color = grid,
      );
      _label(canvas, format(k * step), Offset(plot.left - 6, y(k * step)));
    }
    canvas.drawLine(plot.bottomLeft, plot.bottomRight, Paint()..color = axis);

    if (limit != null) {
      final Paint dash = Paint()
        ..color = text.color!
        ..strokeWidth = 1.5;
      for (double at = plot.left; at < plot.right; at += 10) {
        canvas.drawLine(
          Offset(at, y(limit)),
          Offset(math.min(at + 6, plot.right), y(limit)),
          dash,
        );
      }
      _label(
        canvas,
        limitLabel ?? format(limit),
        Offset(plot.right, y(limit) - labelHeight / 2),
      );
    }

    for (int s = 0; s < lines.length; s++) {
      final List<double> line = lines[s];
      if (line.isEmpty) continue;
      final Path path = Path()..moveTo(x(0), y(line.first));
      for (int i = 1; i < line.length; i++) {
        path.lineTo(x(i), y(line[i]));
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = colors[s]
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round,
      );
    }

    final int? at = index;
    if (at != null) {
      canvas.drawLine(
        Offset(x(at), plot.top),
        Offset(x(at), plot.bottom),
        Paint()..color = axis,
      );
      for (int s = 0; s < lines.length; s++) {
        if (at >= lines[s].length) continue;
        final Offset mark = Offset(x(at), y(lines[s][at]));
        canvas.drawCircle(mark, 6, Paint()..color = surface);
        canvas.drawCircle(mark, 4, Paint()..color = colors[s]);
      }
    }
  }

  /// [value] right-aligned to [end], centred on its height.
  void _label(Canvas canvas, String value, Offset end) {
    final TextPainter painter = TextPainter(
      text: TextSpan(text: value, style: text),
      textDirection: direction,
    )..layout();
    painter.paint(canvas, end - Offset(painter.width, painter.height / 2));
    painter.dispose();
  }

  @override
  bool shouldRepaint(_LinePainter old) => true;
}
