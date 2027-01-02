import 'package:anthology/Widgets/stage_start.dart';
import 'package:anthology/Widgets/Status/status_widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_start.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/browser_text_model.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/language_models.dart';
import 'package:omni_accelerant/Pages/ImageDetectionPage/provenance_panel.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/inference/inference_backend.dart';
import 'package:omni_accelerant/src/inference/text_engine.dart';

/// What a provenance runs on, as the panel shows it; which of the WebGPU builds is for the technical details.
String browserBackendLabel(
  InferenceProvenance? provenance,
  AppLocalizations l10n,
) {
  if (provenance == null) return '';
  return provenance.onGpu
      ? l10n.aiBrowserBackendWebgpu
      : l10n.aiBrowserBackendCpu;
}

/// The browser model's picker, load button, progress, backend and warnings; nothing loads before the click.
class BrowserModelPanel extends StatefulWidget {
  const BrowserModelPanel({
    super.key,
    required this.model,
    required this.backend,
    required this.busy,
    required this.onModel,
    this.modelName = defaultBrowserTextModel,
    this.names = browserTextModels,
    this.heading = true,
  });

  final BrowserTextModel model;

  /// The saved choice; a change after a restore or in Advanced starts the model's own worker anew.
  final BrowserTextBackend backend;

  final bool busy;

  /// The saved choice of [browserTextModels]; a change plans that model, and the load swaps it in.
  final String modelName;

  /// The models to pick from.
  final List<String> names;

  /// Saves another pick.
  final ValueChanged<String> onModel;

  /// False under another start's title, as in the agent mode.
  final bool heading;

  @override
  State<BrowserModelPanel> createState() => _BrowserModelPanelState();
}

class _BrowserModelPanelState extends State<BrowserModelPanel> {
  @override
  void initState() {
    super.initState();
    if (widget.model.state == BrowserModelState.unplanned) {
      widget.model.backend = widget.backend;
      widget.model.model = widget.modelName;
    }
    // After this frame, since planning notifies the page building this panel; it reads only the two manifests.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.model.ensurePlanned();
    });
    _follow();
  }

  /// Hands the model the saved choice, also one made while this panel was not there.
  void _follow() {
    if (widget.backend != widget.model.backend) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.model.setBackend(widget.backend);
      });
    }
    if (widget.modelName != widget.model.model) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.model.setModel(widget.modelName);
      });
    }
  }

  @override
  void didUpdateWidget(BrowserModelPanel old) {
    super.didUpdateWidget(old);
    _follow();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AnimatedBuilder(
      animation: widget.model,
      builder: (context, _) {
        final model = widget.model;
        final plan = model.plan;
        final memory = plan?.memoryGb;
        return StageStart(
          title: widget.heading ? l10n.aiBrowserTitle : null,
          lines: <String>[l10n.aiBrowserPrivate],
          children: <Widget>[
            if (widget.names.length > 1)
              SegmentedButton<String>(
                key: const ValueKey<String>('browserModel'),
                showSelectedIcon: false,
                segments: <ButtonSegment<String>>[
                  for (final name in widget.names)
                    ButtonSegment<String>(
                      value: name,
                      label: Text(modelLabel(name)),
                      icon: modelRecommended(name, widget.names)
                          ? const Icon(Icons.star, size: 16)
                          : null,
                      tooltip: modelRecommended(name, widget.names)
                          ? l10n.aiModelRecommended
                          : null,
                    ),
                ],
                selected: <String>{widget.modelName},
                onSelectionChanged:
                    model.state == BrowserModelState.loading || widget.busy
                    ? null
                    : (names) => widget.onModel(names.first),
              )
            else
              Text(modelLabel(widget.modelName)),
            if (widget.names.length > 1 &&
                modelRecommended(widget.modelName, widget.names))
              const RecommendedMark(),
            if (modelNote(model.model, l10n) case final String note)
              Text(note, textAlign: TextAlign.center),
            if (plan != null && plan.lowMemory && !model.loaded)
              StatusLine(
                tone: StatusTone.warning,
                icon: Icons.memory,
                text: plan.ios
                    ? l10n.aiBrowserLowMemoryIos
                    : l10n.aiBrowserLowMemory(memory == null ? '?' : '$memory'),
              ),
            if (model.errorCode case final String code)
              _refusal(code, model.errorMessage ?? '', l10n),
            ..._stateRows(model, plan, l10n),
          ],
        );
      },
    );
  }

  Widget _refusal(String code, String message, AppLocalizations l10n) =>
      switch (code) {
        // The native download words a failed SHA-256 check the same way.
        'model-hash-mismatch' => StatusNotice.error(
          l10n.aiModelFailedHash,
          icon: Icons.error_outline,
          detail: message,
        ),
        // TP-W8.4: the quota the worker checks before the first byte.
        'storage-quota' => StatusNotice.error(
          l10n.aiModelFailedStorage,
          icon: Icons.error_outline,
          detail: message,
        ),
        _ => inferenceRefusal(
          l10n,
          InferenceProbe.refused(code, message),
          l10n.aiBrowserFailed,
        ),
      };

  /// What the model's state offers: progress while loading, its build once loaded, another try after a refused plan,
  /// else the load button.
  List<Widget> _stateRows(
    BrowserTextModel model,
    TextModelPlan? plan,
    AppLocalizations l10n,
  ) {
    final String backend = browserBackendLabel(plan?.provenance, l10n);
    return switch (model.state) {
      BrowserModelState.loading => <Widget>[
        LinearProgressIndicator(
          value: model.total > 0 ? model.bytes / model.total : null,
        ),
        Text(
          l10n.aiBrowserLoading(
            (model.bytes / 1000000).round(),
            (model.total / 1000000).round(),
          ),
          textAlign: TextAlign.center,
        ),
      ],
      BrowserModelState.loaded => <Widget>[
        StatusLine(
          tone: StatusTone.success,
          icon: Icons.check_circle_outline,
          text: l10n.aiBrowserLoaded(backend),
        ),
      ],
      BrowserModelState.failed when plan == null => <Widget>[
        FilledButton.icon(
          onPressed: model.restart,
          icon: const Icon(Icons.refresh),
          label: Text(l10n.cameraRetry),
        ),
      ],
      _ => <Widget>[
        FilledButton.icon(
          onPressed: plan == null ? null : model.load,
          icon: const Icon(Icons.download),
          label: Text(
            plan == null
                ? l10n.inferencePlanning
                : l10n.aiBrowserLoad(plan.megabytes),
          ),
        ),
        if (plan != null) StageStartNote(l10n.aiBrowserKept(backend)),
      ],
    };
  }
}
