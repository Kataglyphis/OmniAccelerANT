import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/ProfilingPage/profiling_format.dart';
import 'package:omni_accelerant/Pages/ProfilingPage/profiling_section.dart';
import 'package:omni_accelerant/Pages/ProfilingPage/value_bars.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/rust/api/profiling.dart';

/// What the kinds of operator inside the detector's model cost, measured on a press and apart from any recording.
class OperatorsSection extends StatefulWidget {
  const OperatorsSection({
    super.key,
    required this.measure,
    required this.recording,
    required this.color,
    required this.format,
  });

  /// The kinds after these share one bar.
  static const int namedOperators = 12;

  final Future<OperatorProfile> Function() measure;

  /// Whether a recording runs, whose load and threads the measurement would add to.
  final bool recording;
  final Color color;
  final ProfilingFormat format;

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
      hint: l10n.profilingOperatorsHint,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: <Widget>[
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              OutlinedButton.icon(
                onPressed: _measuring || widget.recording ? null : _measure,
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
              if (widget.recording) Text(l10n.profilingOperatorsBusy),
            ],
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

  static const Set<String> _cards = <String>{'cuda', 'migraphx', 'directml'};

  List<Widget> _results(BuildContext context, OperatorProfile profile) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    // Only a graphics card's session is asynchronous; every other provider computes inside the call.
    final bool card = _cards.contains(profile.provider);
    final List<ValueBar> bars = _bars(l10n, profile, card: card);
    return <Widget>[
      Text(
        l10n.profilingOperatorsRun(
          profile.model,
          profile.provider,
          widget.format.time(profile.runUs / 1000),
          profile.runs,
        ),
      ),
      if (card) Text(l10n.profilingOperatorsCard),
      if (card && bars.any((ValueBar bar) => bar.label.endsWith('(CPU)')))
        Text(l10n.profilingOperatorsCpu),
      ValueBars(bars: bars, color: widget.color, format: widget.format.millis),
      Text(l10n.profilingNodes, style: Theme.of(context).textTheme.titleSmall),
      ValueBars(
        bars: <ValueBar>[
          for (final NodeLoad node in profile.slowest)
            ValueBar(
              node.name,
              node.timeUs / 1000,
              note: _shareOf(profile, node.timeUs),
              detail: node.kind,
            ),
        ],
        color: widget.color,
        format: widget.format.millis,
        // The same scale as above, as a single call is a part of its kind.
        scale: bars.fold(0, (double most, bar) => math.max(most, bar.value)),
        namesAbove: true,
      ),
    ];
  }

  /// `CPU` for ONNX Runtime's `CPUExecutionProvider`.
  static String _short(String provider) =>
      provider.replaceFirst('ExecutionProvider', '');

  String _shareOf(OperatorProfile profile, double us) =>
      '${widget.format.whole(100 * us / profile.runUs)} %';

  List<ValueBar> _bars(
    AppLocalizations l10n,
    OperatorProfile profile, {
    required bool card,
  }) {
    final List<OperatorLoad> all = profile.operators;
    // One provider for all of them needs no mention in every name.
    final bool mixed = <String>{for (final o in all) o.provider}.length > 1;
    ValueBar bar(String label, Iterable<OperatorLoad> operators) {
      final double us = operators.fold(0, (sum, o) => sum + o.timeUs);
      final int calls = operators.fold(0, (sum, o) => sum + o.calls);
      return ValueBar(
        label,
        us / 1000,
        note: '${_shareOf(profile, us)} · ${widget.format.whole(calls)}×',
        detail: l10n.profilingOperatorDetail(
          widget.format.one(100 * us / profile.runUs),
          calls,
        ),
      );
    }

    const int named = OperatorsSection.namedOperators;
    final double between = math.max(
      0,
      profile.runUs - all.fold<double>(0, (sum, o) => sum + o.timeUs),
    );
    return <ValueBar>[
      for (final OperatorLoad o in all.take(named))
        bar(
          mixed ? '${o.kind} (${_short(o.provider)})' : o.kind,
          <OperatorLoad>[o],
        ),
      if (all.length > named)
        bar(l10n.profilingOtherOperators, all.skip(named)),
      ValueBar(
        l10n.profilingBetweenOperators,
        between / 1000,
        note: _shareOf(profile, between),
        detail: card
            ? l10n.profilingBetweenOperatorsCard
            : l10n.profilingBetweenOperatorsDetail,
      ),
    ];
  }
}
