import 'dart:async';
import 'dart:convert';

import 'package:anthology/Layout/ResponsiveDesign/single_page.dart';
import 'package:anthology/Media/Files/file_actions.dart';
import 'package:anthology/Pages/Footer/footer.dart';
import 'package:anthology/app_attributes.dart';
import 'package:intl/intl.dart';
import 'package:kataglyphis_native_inference/kataglyphis_native_inference.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/ProfilingPage/load_sections.dart';
import 'package:omni_accelerant/Pages/ProfilingPage/operators_section.dart';
import 'package:omni_accelerant/Pages/ProfilingPage/profiling_chart.dart';
import 'package:omni_accelerant/Pages/ProfilingPage/profiling_section.dart';
import 'package:omni_accelerant/Pages/ProfilingPage/value_bars.dart';
import 'package:omni_accelerant/Pages/StreamPage/webcam_control.dart';
import 'package:omni_accelerant/app_target.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/profiling/profiling_recorder.dart';
import 'package:omni_accelerant/src/profiling/profiling_stats.dart';
import 'package:omni_accelerant/src/profiling/rust_probes.dart';
import 'package:omni_accelerant/src/profiling/trace_export.dart';
import 'package:omni_accelerant/src/rust/api/profiling.dart'
    show LoadSample, OperatorProfile, profilingOperators;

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

  /// How often a running recording is shown; drawing it costs frame time too.
  final Duration refresh;

  @override
  State<ProfilingPage> createState() => _ProfilingPageState();
}

class _ProfilingPageState extends State<ProfilingPage> {
  late final ProfilingRecorder _recorder =
      widget.recorder ?? ProfilingRecorder.instance;
  Timer? _timer;
  bool _visible = true;

  @override
  void initState() {
    super.initState();
    if (_recorder.recording) _follow();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The shell keeps every page alive; an off-screen one must not rebuild into the frames it measures.
    _visible = TickerMode.valuesOf(context).enabled;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _follow() => _timer = Timer.periodic(widget.refresh, (_) {
    if (_visible) setState(() {});
  });

  void _toggle() => setState(() {
    if (_recorder.recording) {
      _recorder.stop();
      _timer?.cancel();
    } else {
      _recorder.start();
      _follow();
    }
  });

  /// The Stream page's model on its device; only the plugin knows where an APK's model lies.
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
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final ThemeData theme = Theme.of(context);
    final List<ProfileSpan> spans = _recorder.spans;
    final bool empty = spans.isEmpty && _recorder.load.isEmpty;
    final int seconds = _recorder.elapsed.inSeconds;
    final Future<OperatorProfile> Function()? measureOperators =
        widget.measureOperators ?? (coreMeasures ? _askTheCore : null);
    return SinglePage(
      footer: widget.footer,
      appAttributes: widget.appAttributes,
      showMediumSizeLayout: widget.appAttributes.showMediumSizeLayout,
      showLargeSizeLayout: widget.appAttributes.showLargeSizeLayout,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 16,
                children: <Widget>[
                  Text(
                    l10n.profilingTitle,
                    style: theme.textTheme.headlineSmall,
                  ),
                  Text(l10n.profilingHint),
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      FilledButton.icon(
                        onPressed: _toggle,
                        icon: Icon(
                          _recorder.recording
                              ? Icons.stop
                              : Icons.fiber_manual_record,
                        ),
                        label: Text(
                          _recorder.recording
                              ? l10n.profilingStop
                              : l10n.profilingRecord,
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: empty ? null : _export,
                        icon: const Icon(Icons.download),
                        label: Text(l10n.profilingExport),
                      ),
                      if (_recorder.recording)
                        Text(l10n.profilingRecording(seconds))
                      else if (!empty)
                        Text(l10n.profilingRecorded(seconds)),
                    ],
                  ),
                  if (_recorder.dropped)
                    Text(l10n.profilingCovered(_recorder.covered.inSeconds)),
                  if (empty)
                    Text(l10n.profilingEmpty)
                  else
                    ..._results(context, spans),
                  if (measureOperators != null)
                    OperatorsSection(
                      measure: measureOperators,
                      color: _colors(context).camera,
                      time: _timeIn(l10n),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Categorical blue, orange and aqua, checked for colour-blind separation on both card surfaces.
  static ({Color build, Color raster, Color camera}) _colors(
    BuildContext context,
  ) => Theme.of(context).brightness == Brightness.dark
      ? (
          build: const Color(0xFF338CED),
          raster: const Color(0xFFE76624),
          camera: const Color(0xFF00A888),
        )
      : (
          build: const Color(0xFF257DE0),
          raster: const Color(0xFFF47230),
          camera: const Color(0xFF00B894),
        );

  /// Words a time in milliseconds.
  static String Function(double ms) _timeIn(AppLocalizations l10n) {
    final NumberFormat number = NumberFormat('#,##0.0', l10n.localeName);
    return (double ms) => switch (ms) {
      >= 1000 => '${number.format(ms / 1000)} s',
      > 0 && < 1 => '${(ms * 1000).round()} µs',
      _ => '${number.format(ms)} ms',
    };
  }

  List<Widget> _results(BuildContext context, List<ProfileSpan> spans) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final ({Color build, Color raster, Color camera}) colors = _colors(context);
    final double told = View.of(context).display.refreshRate;
    final double refreshRate = told > 1 ? told : 60;
    final double budgetMs = 1000 / refreshRate;
    final NumberFormat number = NumberFormat('#,##0.0', l10n.localeName);
    final String Function(double ms) time = _timeIn(l10n);
    final Map<ProfileStep, List<ProfileSpan>> steps =
        <ProfileStep, List<ProfileSpan>>{
          for (final ProfileStep step in ProfileStep.values)
            step: <ProfileSpan>[],
        };
    for (final ProfileSpan span in spans) {
      steps[span.step]!.add(span);
    }
    List<double> millis(ProfileStep step) => <double>[
      for (final ProfileSpan span in steps[step]!) span.durationUs / 1000,
    ];
    final int frames = steps[ProfileStep.uiBuild]!.length;
    final int late = framesOverBudget(spans, (budgetMs * 1000).round());
    final ProfileSpan? camera = steps[ProfileStep.detection]!.lastOrNull;
    final ProfileSpan? answer = steps[ProfileStep.answer]!.lastOrNull;
    final CameraPipeline? pipeline = CameraPipeline.of(spans);
    final List<LoadSample> load = _recorder.load;
    Widget? mean(
      String label,
      double? Function(LoadSample) figure,
    ) => switch (loadLine(load, figure)) {
      final List<double> values => _Tile(
        label: label,
        value:
            '${number.format(values.reduce((a, b) => a + b) / values.length)} %',
      ),
      null => null,
    };

    return <Widget>[
      Wrap(
        spacing: 12,
        runSpacing: 12,
        children: <Widget>[
          if (frames > 0) ...<Widget>[
            _Tile(label: l10n.profilingFrames, value: '$frames'),
            _Tile(
              label: l10n.profilingOverBudget,
              value: '$late (${number.format(100 * late / frames)} %)',
            ),
          ],
          if (camera != null) ...<Widget>[
            _Tile(
              label: l10n.profilingDetectionMedian,
              value: time(
                StepStats.of(
                      steps[ProfileStep.detection]!.map((s) => s.durationUs),
                    )!.medianUs /
                    1000,
              ),
            ),
            _Tile(
              label: l10n.profilingFps,
              value: number.format(camera.args['fps']),
            ),
            if (pipeline != null)
              _Tile(
                label: l10n.profilingLatency,
                value: time(pipeline.total.medianUs / 1000),
              ),
          ],
          if (answer != null) ...<Widget>[
            _Tile(
              label: l10n.profilingFirstToken,
              value: time(answer.args['time_to_first_token_ms']!.toDouble()),
            ),
            _Tile(
              label: l10n.profilingTokensPerSecond,
              value: number.format(answer.args['tokens_per_second']),
            ),
          ],
          ?mean(l10n.profilingAppCpu, (s) => s.appCpu),
          ?mean(l10n.profilingCard, (s) => s.gpu),
        ],
      ),
      if (frames > 0)
        ProfilingSection(
          title: l10n.profilingFrameChart,
          child: ProfilingChart(
            series: <ChartSeries>[
              ChartSeries(
                label: l10n.profilingStepUiBuild,
                color: colors.build,
                values: millis(ProfileStep.uiBuild),
              ),
              ChartSeries(
                label: l10n.profilingStepRaster,
                color: colors.raster,
                values: millis(ProfileStep.raster),
              ),
            ],
            limit: budgetMs,
            limitLabel: l10n.profilingBudget(
              time(budgetMs),
              refreshRate.round(),
            ),
            axisLabel: l10n.profilingFrameAxis,
            format: time,
          ),
        ),
      if (camera != null)
        ProfilingSection(
          title: l10n.profilingDetectionChart,
          child: ProfilingChart(
            series: <ChartSeries>[
              ChartSeries(
                label: l10n.profilingStepDetection,
                color: colors.camera,
                values: millis(ProfileStep.detection),
              ),
            ],
            axisLabel: l10n.profilingDetectionAxis,
            format: time,
          ),
        ),
      if (pipeline != null)
        _PipelineSection(
          pipeline: pipeline,
          color: colors.camera,
          format: time,
        ),
      if (load.isNotEmpty)
        LoadSections(
          load: load,
          threads: _recorder.threads,
          colors: (
            app: colors.build,
            machine: colors.raster,
            card: colors.camera,
          ),
          time: time,
        ),
      if (spans.isNotEmpty)
        ProfilingSection(
          title: l10n.profilingSteps,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              columns: <DataColumn>[
                DataColumn(label: Text(l10n.profilingStep)),
                for (final String column in <String>[
                  l10n.profilingCount,
                  l10n.profilingMedian,
                  l10n.profilingP90,
                  l10n.profilingP99,
                  l10n.profilingMax,
                  l10n.profilingTotal,
                ])
                  DataColumn(label: Text(column), numeric: true),
              ],
              rows: <DataRow>[
                for (final ProfileStep step in ProfileStep.values)
                  if (StepStats.of(steps[step]!.map((s) => s.durationUs))
                      case final StepStats stats)
                    DataRow(
                      cells: <DataCell>[
                        DataCell(Text(_stepName(l10n, step))),
                        DataCell(Text('${stats.count}')),
                        for (final int us in <int>[
                          stats.medianUs,
                          stats.p90Us,
                          stats.p99Us,
                          stats.maxUs,
                          stats.totalUs,
                        ])
                          DataCell(Text(time(us / 1000))),
                      ],
                    ),
              ],
            ),
          ),
        ),
    ];
  }

  String _stepName(AppLocalizations l10n, ProfileStep step) => switch (step) {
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

/// Where a camera frame's time goes between the camera and the app, one bar per part.
class _PipelineSection extends StatelessWidget {
  const _PipelineSection({
    required this.pipeline,
    required this.color,
    required this.format,
  });

  final CameraPipeline pipeline;
  final Color color;
  final String Function(double ms) format;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    String time(int us) => format(us / 1000);
    return ProfilingSection(
      title: l10n.profilingPipeline,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: <Widget>[
          Text(l10n.profilingPipelineHint(pipeline.total.count)),
          ValueBars(
            bars: <ValueBar>[
              for (final MapEntry<CameraPart, StepStats>(
                    key: CameraPart part,
                    value: StepStats stats,
                  )
                  in pipeline.parts.entries)
                (
                  label: _partName(l10n, part),
                  value: stats.medianUs / 1000,
                  detail:
                      '${l10n.profilingP90}: ${time(stats.p90Us)}\n'
                      '${l10n.profilingP99}: ${time(stats.p99Us)}\n'
                      '${l10n.profilingMax}: ${time(stats.maxUs)}',
                ),
            ],
            color: color,
            format: format,
          ),
        ],
      ),
    );
  }

  String _partName(AppLocalizations l10n, CameraPart part) => switch (part) {
    CameraPart.capture => l10n.profilingPartCapture,
    CameraPart.texture => l10n.profilingPartTexture,
    CameraPart.waiting => l10n.profilingPartWaiting,
    CameraPart.readBack => l10n.profilingPartReadBack,
    CameraPart.preprocess => l10n.profilingPartPreprocess,
    CameraPart.model => l10n.profilingPartModel,
    CameraPart.postprocess => l10n.profilingPartPostprocess,
    CameraPart.delivery => l10n.profilingPartDelivery,
  };
}

/// One headline figure.
class _Tile extends StatelessWidget {
  const _Tile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            Text(value, style: theme.textTheme.headlineSmall),
          ],
        ),
      ),
    );
  }
}
