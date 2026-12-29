import 'package:anthology/Widgets/Figures/titled_card.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/ProfilingPage/profiling_format.dart';
import 'package:anthology/Widgets/Figures/value_bars.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/l10n/shared_words.dart';
import 'package:omni_accelerant/src/profiling/profiling_stats.dart';

/// Where a camera frame's time goes between the camera and the app, one bar per part.
class PipelineSection extends StatelessWidget {
  const PipelineSection({
    super.key,
    required this.pipeline,
    required this.offered,
    required this.skipped,
    required this.color,
    required this.format,
  });

  final CameraPipeline pipeline;

  /// How many frames the model could choose from, and how many of them it left out.
  final int offered;
  final int skipped;
  final Color color;
  final ProfilingFormat format;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final double way = pipeline.typicalUs.values.fold(0, (sum, us) => sum + us);
    String time(int us) => format.millis(us / 1000);
    return TitledCard(
      title: l10n.profilingPipeline,
      hint: l10n.profilingPipelineHint(
        pipeline.total.count,
        format.time(way / 1000),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: <Widget>[
          if (skipped > 0) Text(l10n.profilingSkipped(skipped, offered)),
          ValueBars(
            bars: <ValueBar>[
              for (final MapEntry<CameraPart, double>(
                    key: CameraPart part,
                    value: double us,
                  )
                  in pipeline.typicalUs.entries)
                ValueBar(
                  _nameOf(l10n, part),
                  us / 1000,
                  note: format.percent(100 * us / way),
                  detail: _spread(l10n, pipeline.parts[part]!, time),
                ),
            ],
            color: color,
            format: format.millis,
            sequence: true,
          ),
        ],
      ),
    );
  }

  static String _spread(
    AppLocalizations l10n,
    StepStats stats,
    String Function(int us) time,
  ) =>
      '${l10n.shared.profilingMedian}: ${time(stats.medianUs)}\n'
      '${l10n.profilingP90}: ${time(stats.p90Us)}\n'
      '${l10n.profilingP99}: ${time(stats.p99Us)}\n'
      '${l10n.profilingMax}: ${time(stats.maxUs)}';

  static String _nameOf(AppLocalizations l10n, CameraPart part) =>
      switch (part) {
        CameraPart.capture => l10n.profilingPartCapture,
        CameraPart.texture => l10n.profilingPartTexture,
        CameraPart.waiting => l10n.profilingPartWaiting,
        CameraPart.readBack => l10n.profilingPartReadBack,
        CameraPart.preprocess => l10n.shared.profilingPartPreprocess,
        CameraPart.model => l10n.shared.profilingPartModel,
        CameraPart.postprocess => l10n.shared.profilingPartPostprocess,
        CameraPart.delivery => l10n.profilingPartDelivery,
      };
}
