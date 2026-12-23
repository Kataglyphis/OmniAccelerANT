import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/ProfilingPage/profiling_format.dart';

/// One bar of [ValueBars].
@immutable
class ValueBar {
  const ValueBar(this.label, this.value, {this.note, required this.detail});

  final String label;
  final double value;

  /// A second, smaller figure beside the value, such as its share.
  final String? note;

  /// What the pointer adds.
  final String detail;
}

/// Named values as bars, one below the other. Each value stands next to its name, and the pointer shows the rest.
class ValueBars extends StatelessWidget {
  const ValueBars({
    super.key,
    required this.bars,
    required this.color,
    required this.format,
    this.sequence = false,
    this.scale = 0,
    this.namesAbove = false,
  });

  final List<ValueBar> bars;
  final Color color;

  final String Function(double value) format;

  /// The values follow each other in time: each bar starts where the one above ended, and together they fill the width.
  final bool sequence;

  /// The value a full bar stands for, unless one of [bars] is larger.
  final double scale;

  /// Long names stand above their bars in a wide window too, as they always do in a narrow one.
  final bool namesAbove;

  /// From these widths on, at the normal text size, a name has room beside its bar, or beside its figures.
  static const double _barBesideFrom = 640;
  static const double _figuresBesideFrom = 200;
  static const double _notesBesideFrom = 290;

  @override
  Widget build(BuildContext context) {
    final double growth = textGrowth(context);
    final List<double> values = <double>[
      for (final ValueBar bar in bars) bar.value,
    ];
    final double full = sequence
        ? values.fold(0, (double sum, double value) => sum + value)
        : values.fold(scale, math.max);
    final bool notes = bars.any((ValueBar bar) => bar.note != null);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints box) {
        final double room = box.maxWidth / growth;
        final _RowLayout layout = !namesAbove && room >= _barBesideFrom
            ? _RowLayout.oneLine
            : room >= (notes ? _notesBesideFrom : _figuresBesideFrom)
            ? _RowLayout.barBelow
            : _RowLayout.allBelow;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: layout == _RowLayout.oneLine ? 8 : 12,
          children: <Widget>[
            for (final (int i, ValueBar bar) in bars.indexed)
              Tooltip(
                message: '${bar.label}\n${bar.detail}',
                excludeFromSemantics: true,
                child: Semantics(
                  label: <String>[
                    bar.label,
                    ?bar.note,
                    format(bar.value),
                  ].join(', '),
                  tooltip: bar.detail,
                  excludeSemantics: true,
                  child: _BarRow(
                    bar: bar,
                    value: format(bar.value),
                    notes: notes,
                    layout: layout,
                    mark: _Mark(
                      color: color,
                      start: sequence && full > 0
                          ? values.take(i).fold(0.0, (a, b) => a + b) / full
                          : 0,
                      share: full > 0 ? bar.value / full : 0,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// How much of a [_BarRow] stands beside the bar's name.
enum _RowLayout { oneLine, barBelow, allBelow }

/// A bar's name, note, value and [mark].
class _BarRow extends StatelessWidget {
  const _BarRow({
    required this.bar,
    required this.value,
    required this.notes,
    required this.layout,
    required this.mark,
  });

  final ValueBar bar;
  final String value;

  /// Whether any bar of the list has a note, so that all values stay in one column.
  final bool notes;
  final _RowLayout layout;
  final Widget mark;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final double growth = textGrowth(context);
    const List<FontFeature> tabular = <FontFeature>[
      FontFeature.tabularFigures(),
    ];
    final Widget name = Text(bar.label, style: theme.textTheme.bodyMedium);
    final Widget note = Text(
      bar.note ?? '',
      textAlign: TextAlign.end,
      style: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
        fontFeatures: tabular,
      ),
    );
    final Widget figure = Text(
      value,
      textAlign: TextAlign.end,
      style: theme.textTheme.bodyMedium?.copyWith(fontFeatures: tabular),
    );
    final List<Widget> columns = <Widget>[
      if (notes) SizedBox(width: 76 * growth, child: note),
      SizedBox(width: 80 * growth, child: figure),
    ];
    if (layout == _RowLayout.oneLine) {
      return Row(
        spacing: 12,
        children: <Widget>[
          Expanded(flex: 2, child: name),
          ...columns,
          Expanded(flex: 3, child: mark),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 4,
      children: <Widget>[
        if (layout == _RowLayout.barBelow)
          Row(
            spacing: 8,
            children: <Widget>[
              Expanded(child: name),
              ...columns,
            ],
          )
        else ...<Widget>[
          name,
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 12,
            children: <Widget>[if (bar.note != null) note, figure],
          ),
        ],
        mark,
      ],
    );
  }
}

/// A bar over [share] of the width, from [start] of it on; one too short to see still shows as a sliver.
class _Mark extends StatelessWidget {
  const _Mark({required this.color, required this.start, required this.share});

  final Color color;
  final double start;
  final double share;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (BuildContext context, BoxConstraints box) {
      final double width = share > 0 ? math.max(2, box.maxWidth * share) : 0;
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: Padding(
          padding: EdgeInsetsDirectional.only(
            start: math.max(
              0,
              math.min(box.maxWidth * start, box.maxWidth - width),
            ),
          ),
          child: Container(
            width: width,
            height: 14,
            decoration: BoxDecoration(
              color: color,
              borderRadius: const BorderRadiusDirectional.horizontal(
                end: Radius.circular(4),
              ),
            ),
          ),
        ),
      );
    },
  );
}
