import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/src/profiling/profiling_figures.dart';

/// The highest value in each of [slices] equal stretches of a recording, and null in one without any: a long recording
/// keeps its spikes, and a pause stays a pause.
List<TimedValue?> slicePeaks(
  List<TimedValue> points, {
  required double seconds,
  required int slices,
}) {
  final List<TimedValue?> peaks = List<TimedValue?>.filled(slices, null);
  for (final TimedValue point in points) {
    if (point.at < 0 || point.at > seconds) continue;
    final int slice = math.min(
      (point.at / seconds * slices).floor(),
      slices - 1,
    );
    final TimedValue? peak = peaks[slice];
    if (peak == null || point.value > peak.value) peaks[slice] = point;
  }
  return peaks;
}

/// The highest of [points], or null when there is none.
TimedValue? highest(Iterable<TimedValue?> points) => points.nonNulls.fold(
  null,
  (TimedValue? most, TimedValue point) =>
      most == null || point.value > most.value ? point : most,
);

/// The slice closest to [slice] in which any of [lines] has a value, or null when all are empty.
int? nearestSlice(List<List<TimedValue?>> lines, int slice) {
  int? nearest;
  for (int i = 0; i < (lines.firstOrNull?.length ?? 0); i++) {
    if (lines.every((List<TimedValue?> line) => line[i] == null)) continue;
    if (nearest == null || (i - slice).abs() < (nearest - slice).abs()) {
      nearest = i;
    }
  }
  return nearest;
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

/// Where the value axis ends. With [cut] a few far higher values do not flatten the others: it then ends at four times
/// the limit or three times the 90th percentile, whichever is higher.
double axisTop(List<double> values, {double limit = 0, bool cut = false}) {
  double top = values.fold(math.max(limit, 1), math.max);
  if (cut && values.isNotEmpty) {
    final List<double> sorted = values.toList()..sort();
    final double usual = sorted[(sorted.length * 90 + 99) ~/ 100 - 1];
    // Never 0, which a browser's coarse clock may give most steps.
    top = math.min(top, math.max(1, math.max(4 * limit, 3 * usual)));
  }
  final double step = gridStep(top);
  return step * (top / step).ceil();
}

/// The plot of a `ProfilingChart` with its axes.
class ChartPainter extends CustomPainter {
  ChartPainter({
    required this.lines,
    required this.colors,
    required this.seconds,
    required this.answers,
    required this.slice,
    required this.limit,
    required this.cut,
    required this.value,
    required this.moment,
    required this.gutter,
    required this.scaler,
    required this.shade,
    required this.grid,
    required this.axis,
    required this.surface,
    required this.text,
    required this.direction,
  });

  /// Each line's highest value per slice.
  final List<List<TimedValue?>> lines;
  final List<Color> colors;
  final double seconds;
  final List<(double, double)> answers;

  /// The slice that is read out.
  final int? slice;
  final double? limit;
  final bool cut;

  /// Words a value, and a moment of the recording.
  final String Function(double value) value;
  final String Function(double at) moment;
  final double gutter;
  final TextScaler scaler;
  final Color shade;
  final Color grid;
  final Color axis;
  final Color surface;
  final TextStyle text;
  final TextDirection direction;

  late final double _top = axisTop(
    <double>[
      for (final List<TimedValue?> line in lines)
        for (final TimedValue point in line.nonNulls) point.value,
    ],
    limit: limit ?? 0,
    cut: cut,
  );
  late Rect _plot;

  double _x(double at) => _plot.left + at / seconds * _plot.width;

  double _y(double value) =>
      _plot.bottom - math.min(value, _top) / _top * _plot.height;

  Offset _place(TimedValue point) => Offset(_x(point.at), _y(point.value));

  @override
  void paint(Canvas canvas, Size size) {
    final double row = scaler.scale(text.fontSize!) + 6;
    _plot = Rect.fromLTRB(gutter, row, size.width, size.height - row);
    for (final (double from, double to) in answers) {
      canvas.drawRect(
        Rect.fromLTRB(_x(from), _plot.top, _x(to), _plot.bottom),
        Paint()..color = shade,
      );
    }
    _drawAxes(canvas, size);
    if (limit case final double limit) _drawLimit(canvas, _y(limit));
    for (final (int i, List<TimedValue?> line) in lines.indexed) {
      _drawLine(canvas, line.nonNulls.toList(), colors[i]);
    }
    if (cut) _drawCuts(canvas, size);
    if (slice case final int slice) _drawCrosshair(canvas, slice);
  }

  void _drawAxes(Canvas canvas, Size size) {
    final double step = gridStep(_top);
    for (int k = 1; k * step <= _top; k++) {
      final double y = _y(k * step);
      canvas.drawLine(
        Offset(_plot.left, y),
        Offset(_plot.right, y),
        Paint()..color = grid,
      );
      _write(
        canvas,
        value(k * step),
        (Size label) =>
            Offset(_plot.left - 6 - label.width, y - label.height / 2),
      );
    }
    canvas.drawLine(_plot.bottomLeft, _plot.bottomRight, Paint()..color = axis);
    final double apart = gridStep(seconds);
    double free = 0;
    for (int k = 0; k * apart <= seconds; k++) {
      final double x = _x(k * apart);
      canvas.drawLine(
        Offset(x, _plot.bottom),
        Offset(x, _plot.bottom + 4),
        Paint()..color = axis,
      );
      _write(canvas, moment(k * apart), (Size label) {
        final double left = math.min(
          x - label.width / 2,
          size.width - label.width,
        );
        if (left < free) return null;
        free = left + label.width + 8;
        return Offset(left, _plot.bottom + 5);
      });
    }
  }

  void _drawLimit(Canvas canvas, double y) {
    final Paint dash = Paint()
      ..color = text.color!
      ..strokeWidth = 1.5;
    for (double x = _plot.left; x < _plot.right; x += 10) {
      canvas.drawLine(
        Offset(x, y),
        Offset(math.min(x + 6, _plot.right), y),
        dash,
      );
    }
  }

  /// A line through [points]; it ends where a pause begins, and a value on its own is a dot.
  void _drawLine(Canvas canvas, List<TimedValue> points, Color color) {
    final double pause = math.max(2, 2.5 * seconds / lines.first.length);
    final Paint ink = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    int begin = 0;
    for (int i = 1; i <= points.length; i++) {
      if (i < points.length && points[i].at - points[i - 1].at <= pause) {
        continue;
      }
      if (i - begin == 1) {
        canvas.drawCircle(_place(points[begin]), 3, Paint()..color = color);
      } else {
        canvas.drawPath(
          Path()..addPolygon(<Offset>[
            for (final TimedValue point in points.sublist(begin, i))
              _place(point),
          ], false),
          ink,
        );
      }
      begin = i;
    }
  }

  /// A small arrow where a value leaves the chart at its top, and the highest of them in words.
  void _drawCuts(Canvas canvas, Size size) {
    for (final (int i, List<TimedValue?> line) in lines.indexed) {
      for (final TimedValue point in line.nonNulls) {
        if (point.value <= _top) continue;
        canvas.drawPath(
          Path()
            ..moveTo(_x(point.at) - 4, _plot.top)
            ..relativeLineTo(8, 0)
            ..relativeLineTo(-4, -7)
            ..close(),
          Paint()..color = colors[i],
        );
      }
    }
    final TimedValue? most = highest(
      lines.expand((List<TimedValue?> line) => line),
    );
    if (most == null || most.value <= _top) return;
    final double x = _x(most.at);
    _write(
      canvas,
      value(most.value),
      (Size label) => Offset(
        x + 7 + label.width <= size.width ? x + 7 : x - 7 - label.width,
        _plot.top - label.height - 1,
      ),
    );
  }

  void _drawCrosshair(Canvas canvas, int slice) {
    final List<TimedValue?> told = <TimedValue?>[
      for (final List<TimedValue?> line in lines) line[slice],
    ];
    final double x = _x(told.nonNulls.first.at);
    canvas.drawLine(
      Offset(x, _plot.top),
      Offset(x, _plot.bottom),
      Paint()..color = axis,
    );
    for (final (int i, TimedValue? point) in told.indexed) {
      if (point == null) continue;
      canvas.drawCircle(_place(point), 6, Paint()..color = surface);
      canvas.drawCircle(_place(point), 4, Paint()..color = colors[i]);
    }
  }

  /// Writes [words] where [place] puts them for their size; without a place they are left out.
  void _write(Canvas canvas, String words, Offset? Function(Size size) place) {
    final TextPainter painter = TextPainter(
      text: TextSpan(text: words, style: text),
      textScaler: scaler,
      textDirection: direction,
    )..layout();
    final Offset? at = place(painter.size);
    if (at != null) painter.paint(canvas, at);
    painter.dispose();
  }

  @override
  bool shouldRepaint(ChartPainter old) => true;
}
