import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/ProfilingPage/profiling_format.dart';
import 'package:omni_accelerant/Pages/ProfilingPage/profiling_section.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/profiling/profiling_figures.dart';
import 'package:omni_accelerant/src/profiling/profiling_recorder.dart';
import 'package:omni_accelerant/src/profiling/profiling_stats.dart';

/// Which measured step took how long, the one with the largest share first: a table, or a list where that would be cut
/// off.
class StepsSection extends StatelessWidget {
  const StepsSection({
    super.key,
    required this.figures,
    required this.color,
    required this.format,
  });

  final ProfilingFigures figures;
  final Color color;
  final ProfilingFormat format;

  /// What the table needs at the normal text size, in the longer of the two languages.
  static const double _tableFrom = 850;
  static const double _barWidth = 64;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final double tableFrom = _tableFrom * textGrowth(context);
    return ProfilingSection(
      title: l10n.profilingSteps,
      hint: l10n.profilingStepsHint,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints box) =>
            box.maxWidth < tableFrom
            ? _list(context, l10n)
            : _table(context, l10n),
      ),
    );
  }

  /// The total first: it says where the time went. Milliseconds throughout, so that a longer time looks longer.
  List<(String, String)> _told(AppLocalizations l10n, ProfileStep step) {
    final StepStats stats = figures.steps[step]!;
    return <(String, String)>[
      (l10n.profilingTotal, format.one(stats.totalUs / 1000)),
      (l10n.profilingShare, format.percent(figures.shareOf(step))),
      (l10n.profilingCount, format.whole(stats.count)),
      (l10n.profilingMedian, format.two(stats.medianUs / 1000)),
      ('P90', format.two(stats.p90Us / 1000)),
      ('P99', format.two(stats.p99Us / 1000)),
      (l10n.profilingMax, format.two(stats.maxUs / 1000)),
    ];
  }

  Widget _table(BuildContext context, AppLocalizations l10n) {
    final TextStyle? figure = Theme.of(context).textTheme.bodyMedium?.copyWith(
      fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
    );
    final Map<String, String> meanings = <String, String>{
      'P90': l10n.profilingP90,
      'P99': l10n.profilingP99,
    };
    return DataTable(
      horizontalMargin: 0,
      columnSpacing: 12,
      dataRowMinHeight: 32,
      // A name that needs a second line gets it.
      dataRowMaxHeight: double.infinity,
      columns: <DataColumn>[
        DataColumn(label: Text(l10n.profilingStep)),
        const DataColumn(label: SizedBox(width: _barWidth)),
        for (final (String name, _) in _told(l10n, figures.steps.keys.first))
          DataColumn(label: Text(name), tooltip: meanings[name], numeric: true),
      ],
      rows: <DataRow>[
        for (final ProfileStep step in figures.steps.keys)
          DataRow(
            cells: <DataCell>[
              DataCell(Text(_nameOf(l10n, step))),
              DataCell(_bar(step)),
              for (final (_, String value) in _told(l10n, step))
                DataCell(Text(value, style: figure)),
            ],
          ),
      ],
    );
  }

  /// The step's share against the largest one, for the eye.
  Widget _bar(ProfileStep step) {
    final double largest = figures.shareOf(figures.steps.keys.first);
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Container(
        width: largest > 0 ? _barWidth * figures.shareOf(step) / largest : 0,
        height: 10,
        decoration: BoxDecoration(
          color: color,
          borderRadius: const BorderRadiusDirectional.horizontal(
            end: Radius.circular(3),
          ),
        ),
      ),
    );
  }

  Widget _list(BuildContext context, AppLocalizations l10n) {
    final ThemeData theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: <Widget>[
        for (final ProfileStep step in figures.steps.keys)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(_nameOf(l10n, step), style: theme.textTheme.titleSmall),
              Text(
                <String>[
                  for (final (String name, String value) in _told(l10n, step))
                    // The pair stays together when the line wraps.
                    '$name: $value'.replaceAll(' ', '\u00a0'),
                  // A line may end with the dot, but not begin with it.
                ].join('\u00a0· '),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
      ],
    );
  }

  static String _nameOf(AppLocalizations l10n, ProfileStep step) =>
      switch (step) {
        ProfileStep.uiBuild => l10n.profilingStepUiBuild,
        ProfileStep.raster => l10n.profilingStepRaster,
        ProfileStep.capture => l10n.profilingStepCapture,
        ProfileStep.display => l10n.profilingStepDisplay,
        ProfileStep.readBack => l10n.profilingStepReadBack,
        ProfileStep.preprocess => l10n.profilingStepPreprocess,
        ProfileStep.model => l10n.profilingStepModel,
        ProfileStep.postprocess => l10n.profilingStepPostprocess,
        ProfileStep.publish => l10n.profilingStepPublish,
        ProfileStep.detection => l10n.profilingStepDetection,
        ProfileStep.answer => l10n.profilingStepAnswer,
      };
}
