import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// One bar of [ValueBars]: its name, its value and what the pointer adds.
typedef ValueBar = ({String label, double value, String detail});

/// Named values as bars, one below the other; the value stands beside its bar, and the pointer shows the rest.
class ValueBars extends StatelessWidget {
  const ValueBars({
    super.key,
    required this.bars,
    required this.color,
    required this.format,
  });

  final List<ValueBar> bars;
  final Color color;

  final String Function(double value) format;

  /// Below this width a name stands above its bar instead of beside it.
  static const double _besideFrom = 560;

  @override
  Widget build(BuildContext context) {
    final TextStyle? text = Theme.of(context).textTheme.bodyMedium;
    final TextStyle? figures = text?.copyWith(
      fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
    );
    final double longest = bars.fold(0, (max, bar) => math.max(max, bar.value));
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints box) {
        final bool beside = box.maxWidth >= _besideFrom;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: beside ? 8 : 12,
          children: <Widget>[
            for (final ValueBar bar in bars)
              Tooltip(
                message: bar.detail,
                child: Semantics(
                  label: '${bar.label}: ${format(bar.value)}',
                  excludeSemantics: true,
                  child: _row(bar, longest, beside, text, figures),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _row(
    ValueBar bar,
    double longest,
    bool beside,
    TextStyle? text,
    TextStyle? figures,
  ) {
    final Widget name = Text(bar.label, style: text);
    final Widget value = SizedBox(
      width: 88,
      child: Text(format(bar.value), style: figures, textAlign: TextAlign.end),
    );
    // A value far below the largest still shows as a sliver.
    final Widget mark = LayoutBuilder(
      builder: (BuildContext context, BoxConstraints box) => Align(
        alignment: AlignmentDirectional.centerStart,
        child: Container(
          width: longest <= 0
              ? 0
              : math.max(2, box.maxWidth * bar.value / longest),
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
    return beside
        ? Row(
            spacing: 8,
            children: <Widget>[
              SizedBox(width: 200, child: name),
              Expanded(child: mark),
              value,
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 4,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(child: name),
                  value,
                ],
              ),
              mark,
            ],
          );
  }
}
