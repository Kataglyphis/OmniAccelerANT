import 'dart:async';
import 'dart:convert';

import 'package:anthology/Media/Files/file_actions.dart';
import 'package:anthology/Pages/Footer/footer.dart';
import 'package:anthology/app_attributes.dart';
import 'package:flutter/foundation.dart' show kDebugMode, kIsWeb;
import 'package:kataglyphis_native_inference/kataglyphis_native_inference.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_page_frame.dart'
    show AiPageFrame;
import 'package:omni_accelerant/Pages/ProfilingPage/operators_section.dart';
import 'package:omni_accelerant/Pages/ProfilingPage/pipeline_section.dart';
import 'package:omni_accelerant/Pages/ProfilingPage/profiling_colors.dart';
import 'package:omni_accelerant/Pages/ProfilingPage/profiling_format.dart';
import 'package:omni_accelerant/Pages/ProfilingPage/profiling_tiles.dart';
import 'package:omni_accelerant/Pages/ProfilingPage/steps_section.dart';
import 'package:omni_accelerant/Pages/ProfilingPage/threads_section.dart';
import 'package:omni_accelerant/Pages/ProfilingPage/timeline_sections.dart';
import 'package:omni_accelerant/Pages/StreamPage/webcam_control.dart';
import 'package:omni_accelerant/app_target.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/profiling/profiling_figures.dart';
import 'package:omni_accelerant/src/profiling/profiling_recorder.dart';
import 'package:omni_accelerant/src/profiling/profiling_stats.dart';
import 'package:omni_accelerant/src/profiling/rust_probes.dart';
import 'package:omni_accelerant/src/profiling/trace_export.dart';
import 'package:omni_accelerant/src/rust/api/profiling.dart'
    show OperatorProfile, profilingOperators;

/// Where the time goes in debug and profile builds, over one recording of the [ProfilingRecorder].
class ProfilingPage extends StatefulWidget {
  const ProfilingPage({
    super.key,
    required this.appAttributes,
    required this.footer,
    this.recorder,
    this.measureOperators,
    this.refresh = const Duration(milliseconds: 500),
  });

  final AppAttributes appAttributes;
  final Footer footer;

  /// Injected by widget tests; the app records with [ProfilingRecorder.instance].
  final ProfilingRecorder? recorder;

  /// Injected by widget tests; the app asks its Rust core, when that core measures.
  final Future<OperatorProfile> Function()? measureOperators;

  /// The least time between two looks at a running recording.
  final Duration refresh;

  @override
  State<ProfilingPage> createState() => _ProfilingPageState();
}

class _ProfilingPageState extends State<ProfilingPage> {
  late final ProfilingRecorder _recorder =
      widget.recorder ?? ProfilingRecorder.instance;
  Timer? _timer;

  /// When a press last started or stopped the recording, and the page had shown it.
  int _pressedUs = -_doubleClickUs;
  static const int _doubleClickUs = 500000;

  /// Whether the model's operations are being timed. A recording would hold that load as if it were the app's.
  bool _measuring = false;
  bool _visible = true;

  /// What the page showed last. Off screen it keeps that: working it out anew would slow the next page's first frame.
  Widget? _shown;

  @override
  void initState() {
    super.initState();
    if (_recorder.recording) _follow();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The shell keeps every page alive; only the visible one has its tickers on.
    _visible = TickerMode.valuesOf(context).enabled;
    _recorder.pageVisible(visible: _visible);
  }

  @override
  void dispose() {
    _recorder.pageVisible(visible: false);
    _timer?.cancel();
    super.dispose();
  }

  /// Looks at the running recording again and again. [drawing] is what the last look cost; it takes a twentieth of the
  /// time at most, because a camera result that arrives meanwhile has to wait.
  void _follow([Duration drawing = Duration.zero]) {
    final Duration pause = drawing * 20 > widget.refresh
        ? drawing * 20
        : widget.refresh;
    _timer = Timer(pause, () {
      if (!_visible) return _follow();
      late final int beginUs;
      setState(() {});
      WidgetsBinding.instance
        // A hidden window draws its frame only once it is back, and that wait costs nothing.
        ..scheduleFrameCallback((_) => beginUs = _recorder.now())
        ..addPostFrameCallback((_) {
          if (mounted && _recorder.recording) {
            _follow(Duration(microseconds: _recorder.now() - beginUs));
          }
        });
    });
  }

  void _toggle() {
    final int now = _recorder.now();
    // The second half of a double click would undo the first, and a new recording replaces the old one.
    if (now - _pressedUs < _doubleClickUs) return;
    _pressedUs = now;
    if (_recorder.recording) {
      _recorder.stop();
      _timer?.cancel();
    } else {
      _recorder.start();
      _follow();
    }
    setState(() {});
    // A click made while this look was drawn is handled only after it.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _pressedUs = _recorder.now(),
    );
  }

  Future<OperatorProfile> _measure(
    Future<OperatorProfile> Function() operators,
  ) async {
    setState(() => _measuring = true);
    try {
      return await operators();
    } finally {
      if (mounted) setState(() => _measuring = false);
    }
  }

  /// The live camera page's model on its device; only the plugin knows where an APK's model lies.
  static Future<OperatorProfile> _askTheCore() async => profilingOperators(
    modelPath: currentAppTarget == AppTarget.mobile
        ? await NativeInferenceChannel.detectorModel() ?? ''
        : WebcamControl.instance.modelPath,
    device: WebcamControl.instance.device,
  );

  Future<void> _export() async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final FileActions files = FileActionsScope.of(context);
    final String stamp = DateTime.now()
        .toIso8601String()
        .substring(0, 19)
        .replaceAll(':', '-');
    try {
      await files.saveBytes(
        utf8.encode(
          chromeTrace(
            _recorder.spans,
            load: _recorder.load,
            threads: _recorder.threads,
          ),
        ),
        'omni-profile-$stamp.json',
        'application/json',
      );
    } on Object catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.profilingExportFailed('$error'))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final Widget? shown = _shown;
    return shown != null && !_visible ? shown : _shown = _look(context);
  }

  Widget _look(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final ThemeData theme = Theme.of(context);
    final ProfilingFigures figures = ProfilingFigures(_recorder);
    final bool empty = figures.steps.isEmpty && figures.load.isEmpty;
    final Future<OperatorProfile> Function()? measureOperators =
        widget.measureOperators ?? (coreMeasures ? _askTheCore : null);
    return AiPageFrame(
      appAttributes: widget.appAttributes,
      footer: widget.footer,
      children: <Widget>[
        Semantics(
          header: true,
          child: Text(
            l10n.profilingTitle,
            style: theme.textTheme.headlineSmall,
          ),
        ),
        Text(l10n.profilingHint),
        if (kDebugMode)
          Text(
            l10n.profilingDebugBuild,
            style: TextStyle(color: theme.colorScheme.error),
          ),
        if (measureOperators == null)
          Text(kIsWeb ? l10n.profilingNoCoreWeb : l10n.profilingNoCore),
        _buttons(l10n, empty: empty),
        if (_recorder.dropped)
          Text(l10n.profilingCovered(_recorder.covered.inSeconds)),
        if (empty) Text(l10n.profilingEmpty),
        ..._results(
          context,
          figures,
          empty: empty,
          measureOperators: measureOperators,
        ),
      ],
    );
  }

  Widget _buttons(AppLocalizations l10n, {required bool empty}) {
    final bool recording = _recorder.recording;
    final int seconds = _recorder.elapsed.inSeconds;
    return Wrap(
      spacing: 12,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        FilledButton.icon(
          onPressed: _measuring ? null : _toggle,
          icon: Icon(recording ? Icons.stop : Icons.fiber_manual_record),
          label: Text(
            recording
                ? l10n.profilingStop
                : empty
                ? l10n.profilingRecord
                : l10n.profilingRecordAgain,
          ),
        ),
        OutlinedButton.icon(
          onPressed: empty ? null : _export,
          icon: const Icon(Icons.download),
          label: Text(l10n.profilingExport),
        ),
        if (recording)
          Text(l10n.profilingRecording(seconds))
        else if (!empty)
          Text(l10n.profilingRecorded(seconds)),
      ],
    );
  }

  /// Where the time went, from the whole to its parts, and then the same recording over time.
  List<Widget> _results(
    BuildContext context,
    ProfilingFigures figures, {
    required bool empty,
    required Future<OperatorProfile> Function()? measureOperators,
  }) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final ProfilingFormat format = ProfilingFormat(l10n.localeName);
    final ProfilingColors colors = profilingColors(context);
    // Flutter always says 60 Hz in a browser, which does not tell the rate.
    final double told = kIsWeb ? 0 : View.of(context).display.refreshRate;
    final double hertz = told > 1 ? told : 60;
    final double budgetMs = 1000 / hertz;
    return <Widget>[
      if (!empty)
        ProfilingTiles(figures: figures, budgetMs: budgetMs, format: format),
      if (figures.steps.isNotEmpty)
        StepsSection(figures: figures, color: colors.first, format: format),
      if (figures.pipeline case final CameraPipeline pipeline)
        PipelineSection(
          pipeline: pipeline,
          offered: figures.offered,
          skipped: figures.skipped,
          color: colors.third,
          format: format,
        ),
      if (measureOperators != null)
        OperatorsSection(
          // Keeps its result while the cards around it come and go.
          key: const ValueKey<String>('operators'),
          measure: () => _measure(measureOperators),
          recording: _recorder.recording,
          color: colors.third,
          format: format,
        ),
      if (figures.threads.isNotEmpty)
        ThreadsSection(
          threads: figures.threads,
          color: colors.first,
          format: format,
        ),
      if (!empty)
        TimelineSections(
          figures: figures,
          budgetMs: budgetMs,
          budgetLabel: told > 1
              ? l10n.profilingBudget(format.time(budgetMs), hertz.round())
              : l10n.profilingBudgetAssumed(
                  format.time(budgetMs),
                  hertz.round(),
                ),
          format: format,
        ),
    ];
  }
}
