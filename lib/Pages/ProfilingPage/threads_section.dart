import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/ProfilingPage/profiling_format.dart';
import 'package:omni_accelerant/Pages/ProfilingPage/profiling_section.dart';
import 'package:omni_accelerant/Pages/ProfilingPage/value_bars.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/rust/api/profiling.dart' show ThreadLoad;

/// Which of the app's threads computed, whatever they did; it covers what no probe times.
class ThreadsSection extends StatelessWidget {
  const ThreadsSection({
    super.key,
    required this.threads,
    required this.color,
    required this.format,
  });

  /// The threads after these share one bar, and so do those far below the busiest.
  static const int named = 12;

  /// The busiest first.
  final List<ThreadLoad> threads;
  final Color color;
  final ProfilingFormat format;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final double least = threads.first.coreShare / 100;
    final List<ThreadLoad> shown = threads
        .take(named)
        .takeWhile((ThreadLoad thread) => thread.coreShare >= least)
        .toList();
    return ProfilingSection(
      title: l10n.profilingThreads,
      hint: l10n.profilingThreadsHint,
      child: ValueBars(
        bars: <ValueBar>[
          for (final ThreadLoad thread in shown)
            _bar(l10n, _nameOf(l10n, thread), <ThreadLoad>[thread]),
          if (threads.length > shown.length)
            _bar(l10n, l10n.profilingOtherThreads, threads.skip(shown.length)),
        ],
        color: color,
        format: format.percent,
        // A full bar is a core used up, unless several threads of one name need more than one.
        scale: 100,
      ),
    );
  }

  static String _nameOf(AppLocalizations l10n, ThreadLoad thread) {
    final String name = thread.name.isEmpty
        ? l10n.profilingUnnamedThreads
        : thread.name;
    return thread.threads > 1
        ? l10n.profilingThreadsOf(name, thread.threads)
        : name;
  }

  ValueBar _bar(
    AppLocalizations l10n,
    String label,
    Iterable<ThreadLoad> threads,
  ) => ValueBar(
    label,
    threads.fold(0, (double sum, ThreadLoad t) => sum + t.coreShare),
    detail: l10n.profilingThreadDetail(
      format.time(threads.fold(0, (double sum, t) => sum + t.cpuMs)),
      threads.fold(0, (int sum, ThreadLoad t) => sum + t.threads),
    ),
  );
}
