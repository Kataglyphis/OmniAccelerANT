import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/ProfilingPage/profiling_chart.dart';
import 'package:omni_accelerant/Pages/ProfilingPage/profiling_section.dart';
import 'package:omni_accelerant/Pages/ProfilingPage/value_bars.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/rust/api/profiling.dart';

/// One figure over all samples, or null when none has it; a sample without it repeats the one before.
List<double>? loadLine(
  List<LoadSample> load,
  double? Function(LoadSample sample) figure,
) {
  final double? first = load.map(figure).nonNulls.firstOrNull;
  if (first == null) return null;
  double last = first;
  return <double>[
    for (final LoadSample sample in load) last = figure(sample) ?? last,
  ];
}

/// Which of the app's threads computed, and what the app, the machine and its graphics card used meanwhile.
class LoadSections extends StatelessWidget {
  const LoadSections({
    super.key,
    required this.load,
    required this.threads,
    required this.colors,
    required this.time,
  });

  /// The threads after these share one bar.
  static const int namedThreads = 12;

  final List<LoadSample> load;

  /// The busiest first.
  final List<ThreadLoad> threads;
  final ({Color app, Color machine, Color card}) colors;

  /// Words a time in milliseconds.
  final String Function(double ms) time;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final NumberFormat share = NumberFormat('#,##0.0', l10n.localeName);
    final NumberFormat whole = NumberFormat('#,##0', l10n.localeName);
    String percent(double value) => '${share.format(value)} %';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: <Widget>[
        if (threads.isNotEmpty)
          ProfilingSection(
            title: l10n.profilingThreads,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: <Widget>[
                Text(l10n.profilingThreadsHint),
                ValueBars(
                  bars: _threadBars(l10n),
                  color: colors.app,
                  format: percent,
                ),
              ],
            ),
          ),
        ProfilingSection(
          title: l10n.profilingLoad,
          child: ProfilingChart(
            series: _series(<(String, Color, double? Function(LoadSample))>[
              (l10n.profilingLoadApp, colors.app, (s) => s.appCpu),
              (l10n.profilingLoadMachine, colors.machine, (s) => s.machineCpu),
              (l10n.profilingLoadCard, colors.card, (s) => s.gpu),
            ]),
            axisLabel: l10n.profilingLoadAxis,
            format: percent,
          ),
        ),
        ProfilingSection(
          title: l10n.profilingMemory,
          child: ProfilingChart(
            series: _series(<(String, Color, double? Function(LoadSample))>[
              (l10n.profilingMemoryApp, colors.app, (s) => s.appMemoryMib),
              (l10n.profilingMemoryCard, colors.card, (s) => s.gpuMemoryMib),
            ]),
            axisLabel: l10n.profilingLoadAxis,
            format: (double mib) => '${whole.format(mib)} MiB',
          ),
        ),
      ],
    );
  }

  List<ChartSeries> _series(
    List<(String, Color, double? Function(LoadSample))> figures,
  ) => <ChartSeries>[
    for (final (String label, Color color, double? Function(LoadSample) figure)
        in figures)
      if (loadLine(load, figure) case final List<double> values)
        ChartSeries(label: label, color: color, values: values),
  ];

  List<ValueBar> _threadBars(AppLocalizations l10n) {
    ValueBar bar(String label, Iterable<ThreadLoad> threads) => (
      label: label,
      value: threads.fold(0, (sum, thread) => sum + thread.coreShare),
      detail: l10n.profilingThreadDetail(
        time(threads.fold(0, (sum, thread) => sum + thread.cpuMs)),
        threads.fold(0, (sum, thread) => sum + thread.threads),
      ),
    );
    return <ValueBar>[
      for (final ThreadLoad thread in threads.take(namedThreads))
        bar(
          thread.name.isEmpty ? l10n.profilingUnnamedThreads : thread.name,
          <ThreadLoad>[thread],
        ),
      if (threads.length > namedThreads)
        bar(l10n.profilingOtherThreads, threads.skip(namedThreads)),
    ];
  }
}
