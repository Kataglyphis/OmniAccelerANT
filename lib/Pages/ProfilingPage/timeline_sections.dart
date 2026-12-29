import 'package:anthology/Widgets/Figures/figure_colors.dart';
import 'package:anthology/Widgets/Figures/line_chart.dart';
import 'package:anthology/Widgets/Figures/line_chart_painter.dart'
    show TimedValue;
import 'package:anthology/Widgets/Figures/titled_card.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/ProfilingPage/profiling_format.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/profiling/profiling_figures.dart';
import 'package:omni_accelerant/src/profiling/profiling_recorder.dart';

/// The whole recording over time: frames, detections, load and memory, all over the same seconds.
class TimelineSections extends StatelessWidget {
  const TimelineSections({
    super.key,
    required this.figures,
    required this.budgetMs,
    required this.budgetLabel,
    required this.format,
  });

  final ProfilingFigures figures;

  /// How long a frame may take on this display, and how the page words that.
  final double budgetMs;
  final String budgetLabel;
  final ProfilingFormat format;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final FigureColors colors = figureColors(context);
    final List<(String, LineChart)> charts = <(String, LineChart)>[
      ?_chart(
        l10n,
        l10n.profilingFrameChart,
        <(String, Color, List<TimedValue>)>[
          (
            l10n.profilingStepUiBuild,
            colors.first,
            figures.overTime(ProfileStep.uiBuild),
          ),
          (
            l10n.profilingStepRaster,
            colors.second,
            figures.overTime(ProfileStep.raster),
          ),
        ],
        format.time,
        limit: budgetMs,
        limitLabel: budgetLabel,
        cut: true,
      ),
      ?_chart(
        l10n,
        l10n.profilingDetectionChart,
        <(String, Color, List<TimedValue>)>[
          (
            l10n.profilingStepDetection,
            colors.third,
            figures.overTime(ProfileStep.detection),
          ),
        ],
        format.time,
        cut: true,
      ),
      ?_chart(l10n, l10n.profilingLoad, <(String, Color, List<TimedValue>)>[
        (l10n.profilingLoadApp, colors.first, figures.loadOf((s) => s.appCpu)),
        (
          l10n.profilingLoadMachine,
          colors.second,
          figures.loadOf((s) => s.machineCpu),
        ),
        (l10n.profilingLoadCard, colors.third, figures.loadOf((s) => s.gpu)),
      ], format.percent),
      ?_chart(l10n, l10n.profilingMemory, <(String, Color, List<TimedValue>)>[
        (
          l10n.profilingMemoryApp,
          colors.first,
          figures.loadOf((s) => s.appMemoryMib),
        ),
        (
          l10n.profilingMemoryCard,
          colors.third,
          figures.loadOf((s) => s.gpuMemoryMib),
        ),
      ], format.memory),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: <Widget>[
        for (final (int i, (String title, LineChart chart)) in charts.indexed)
          TitledCard(
            title: title,
            hint: i == 0 ? l10n.profilingChartsHint : null,
            child: chart,
          ),
      ],
    );
  }

  /// A chart of the [lines] that were measured, with its title, or none when none was.
  (String, LineChart)? _chart(
    AppLocalizations l10n,
    String title,
    List<(String, Color, List<TimedValue>)> lines,
    String Function(double value) words, {
    double? limit,
    String? limitLabel,
    bool cut = false,
  }) {
    final List<ChartSeries> series = <ChartSeries>[
      for (final (String label, Color color, List<TimedValue> points) in lines)
        if (points.isNotEmpty)
          ChartSeries(label: label, color: color, points: points),
    ];
    return series.isEmpty
        ? null
        : (
            title,
            LineChart(
              series: series,
              seconds: figures.seconds,
              shaded: figures.answers,
              shadedLabel: l10n.profilingAnswer,
              format: words,
              limit: limit,
              limitLabel: limitLabel,
              cut: cut,
            ),
          );
  }
}
