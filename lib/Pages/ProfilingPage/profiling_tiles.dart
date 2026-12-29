import 'package:anthology/Widgets/Figures/figure_tiles.dart';
import 'package:anthology/Widgets/Figures/line_chart_painter.dart'
    show TimedValue;
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/ProfilingPage/profiling_format.dart';
import 'package:omni_accelerant/app_target.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/profiling/profiling_figures.dart';
import 'package:omni_accelerant/src/profiling/profiling_recorder.dart';
import 'package:omni_accelerant/src/profiling/profiling_stats.dart';

/// The recording's headline figures.
class ProfilingTiles extends StatelessWidget {
  const ProfilingTiles({
    super.key,
    required this.figures,
    required this.budgetMs,
    required this.format,
  });

  final ProfilingFigures figures;

  /// How long a frame may take on this display.
  final double budgetMs;
  final ProfilingFormat format;

  @override
  Widget build(BuildContext context) => FigureTiles(
    figures: <Figure>[
      for (final (String name, String value) in _told(
        AppLocalizations.of(context)!,
      ))
        (name: name, value: value),
    ],
  );

  /// Each figure's name and value, as far as the recording holds it.
  List<(String, String)> _told(AppLocalizations l10n) {
    final int frames = figures.spans[ProfileStep.uiBuild]!.length;
    final int late = framesOverBudget(
      figures.spans[ProfileStep.uiBuild]!.followedBy(
        figures.spans[ProfileStep.raster]!,
      ),
      (budgetMs * 1000).round(),
    );
    final ProfileSpan? answer = figures.spans[ProfileStep.answer]!.lastOrNull;
    // A sample tells of the time since the one before it, and the first comes sooner than the others.
    String? mean(List<TimedValue> line) {
      double sum = 0;
      double from = 0;
      for (final TimedValue sample in line) {
        sum += sample.value * (sample.at - from);
        from = sample.at;
      }
      return from > 0 ? format.percent(sum / from) : null;
    }

    return <(String, String)>[
      if (frames > 0) ...<(String, String)>[
        (l10n.profilingFrames, format.whole(frames)),
        (
          l10n.profilingOverBudget(format.time(budgetMs)),
          '${format.whole(late)} (${format.percent(100 * late / frames)})',
        ),
      ],
      if (figures.steps[ProfileStep.detection] case final StepStats detection)
        (l10n.profilingDetectionMedian, format.time(detection.medianUs / 1000)),
      if (_medianRate() case final double rate)
        (
          currentAppTarget == AppTarget.mobile
              ? l10n.profilingFpsAtMostTwo
              : l10n.profilingFps,
          format.one(rate),
        ),
      if (figures.pipeline case final CameraPipeline pipeline)
        (l10n.profilingLatency, format.time(pipeline.total.medianUs / 1000)),
      if (answer != null) ...<(String, String)>[
        (
          l10n.profilingFirstToken,
          format.time(answer.args['time_to_first_token_ms']!.toDouble()),
        ),
        // 0 is an answer too short for a rate.
        if (answer.args['tokens_per_second'] case final num rate when rate > 0)
          (l10n.profilingTokensPerSecond, format.one(rate)),
      ],
      if (mean(figures.loadOf((s) => s.appCpu)) case final String share)
        (l10n.profilingAppCpu, share),
      if (mean(figures.loadOf((s) => s.gpu)) case final String share)
        (l10n.profilingCard, share),
    ];
  }

  /// The rate each detection reports is the one of its moment; the last alone would be that of this page's visit. The
  /// first after a camera's start has none yet.
  double? _medianRate() {
    final List<double> rates = <double>[
      for (final ProfileSpan span in figures.spans[ProfileStep.detection]!)
        if (span.args['fps'] case final num fps when fps > 0) fps.toDouble(),
    ]..sort();
    return rates.isEmpty ? null : rates[(rates.length - 1) ~/ 2];
  }
}
