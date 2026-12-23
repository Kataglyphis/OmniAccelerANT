import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/ProfilingPage/profiling_section.dart';
import 'package:omni_accelerant/Pages/ProfilingPage/value_bars.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/rust/api/profiling.dart';

/// What the kinds of operator inside the detector's model cost, measured on a press and apart from any recording.
class OperatorsSection extends StatefulWidget {
  const OperatorsSection({
    super.key,
    required this.measure,
    required this.color,
    required this.time,
  });

  /// The kinds after these share one bar.
  static const int namedOperators = 12;

  final Future<OperatorProfile> Function() measure;
  final Color color;

  /// Words a time in milliseconds.
  final String Function(double ms) time;

  @override
  State<OperatorsSection> createState() => _OperatorsSectionState();
}

class _OperatorsSectionState extends State<OperatorsSection> {
  bool _measuring = false;
  OperatorProfile? _profile;
  String? _error;

  Future<void> _measure() async {
    setState(() {
      _measuring = true;
      _error = null;
    });
    OperatorProfile? profile;
    String? error;
    try {
      profile = await widget.measure();
    } on Object catch (reason) {
      error = '$reason';
    }
    if (!mounted) return;
    setState(() {
      _measuring = false;
      _profile = profile ?? _profile;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    return ProfilingSection(
      title: l10n.profilingOperators,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: <Widget>[
          Text(l10n.profilingOperatorsHint),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton.icon(
              onPressed: _measuring ? null : _measure,
              icon: _measuring
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.timer_outlined),
              label: Text(
                _measuring
                    ? l10n.profilingOperatorsMeasuring
                    : l10n.profilingOperatorsMeasure,
              ),
            ),
          ),
          if (_error case final String error)
            Text(
              l10n.profilingOperatorsFailed(error),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          if (_profile case final OperatorProfile profile)
            ..._results(context, profile),
        ],
      ),
    );
  }

  List<Widget> _results(BuildContext context, OperatorProfile profile) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final TextStyle? heading = Theme.of(context).textTheme.titleSmall;
    String time(double us) => widget.time(us / 1000);
    return <Widget>[
      Text(
        l10n.profilingOperatorsRun(
          profile.model,
          profile.provider,
          time(profile.runUs),
          profile.runs,
        ),
      ),
      // Only a graphics card's session is asynchronous; every other provider computes inside the call.
      if (_cards.contains(profile.provider)) Text(l10n.profilingOperatorsCard),
      ValueBars(bars: _bars(l10n, profile), color: widget.color, format: time),
      Text(l10n.profilingNodes, style: heading),
      ValueBars(
        bars: <ValueBar>[
          for (final NodeLoad node in profile.slowest)
            (label: node.name, value: node.timeUs, detail: node.kind),
        ],
        color: widget.color,
        format: time,
      ),
    ];
  }

  static const Set<String> _cards = <String>{'cuda', 'migraphx', 'directml'};

  /// `CPU` for ONNX Runtime's `CPUExecutionProvider`.
  static String _short(String provider) =>
      provider.replaceFirst('ExecutionProvider', '');

  List<ValueBar> _bars(AppLocalizations l10n, OperatorProfile profile) {
    final NumberFormat percent = NumberFormat('#,##0.0', l10n.localeName);
    // One provider for all of them needs no mention in every name.
    final bool mixed =
        profile.operators.map((OperatorLoad o) => o.provider).toSet().length >
        1;
    ValueBar bar(String label, Iterable<OperatorLoad> operators) {
      final double us = operators.fold(0, (sum, o) => sum + o.timeUs);
      return (
        label: label,
        value: us,
        detail: l10n.profilingOperatorDetail(
          percent.format(100 * us / profile.runUs),
          operators.fold(0, (sum, o) => sum + o.calls),
        ),
      );
    }

    final List<OperatorLoad> all = profile.operators;
    const int named = OperatorsSection.namedOperators;
    final double inside = all.fold(0, (sum, o) => sum + o.timeUs);
    return <ValueBar>[
      for (final OperatorLoad o in all.take(named))
        bar(
          mixed ? '${o.kind} (${_short(o.provider)})' : o.kind,
          <OperatorLoad>[o],
        ),
      if (all.length > named)
        bar(l10n.profilingOtherOperators, all.skip(named)),
      (
        label: l10n.profilingBetweenOperators,
        value: (profile.runUs - inside).clamp(0, double.infinity),
        detail: l10n.profilingBetweenOperatorsDetail,
      ),
    ];
  }
}
