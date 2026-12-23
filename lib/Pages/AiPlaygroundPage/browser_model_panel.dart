import 'package:anthology/Widgets/Status/status_widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_start.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/browser_text_model.dart';
import 'package:omni_accelerant/Pages/ImageDetectionPage/provenance_panel.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/inference/inference_backend.dart';
import 'package:omni_accelerant/src/inference/text_engine.dart';

/// The picker's label for a browser model's manifest name.
String browserModelLabel(String name) => switch (name) {
  'smollm2_135m_instruct_web' => 'SmolLM2-135M',
  'qwen3_0_6b' => 'Qwen3-0.6B',
  _ => name,
};

/// What a browser model is good for, in one line; one the page does not know has none.
String? browserModelNote(String name, AppLocalizations l10n) => switch (name) {
  'smollm2_135m_instruct_web' => l10n.aiBrowserSmolLm,
  'qwen3_0_6b' => l10n.aiBrowserQwen,
  _ => null,
};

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
    this.heading = true,
  });

  final BrowserTextModel model;

  /// The saved choice; a change after a restore or in Advanced starts the model's own worker anew.
  final BrowserTextBackend backend;

  final bool busy;

  /// The saved choice of [browserTextModels]; a change plans that model, and the load swaps it in.
  final String modelName;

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
  }

  @override
  void didUpdateWidget(BrowserModelPanel old) {
    super.didUpdateWidget(old);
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
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AnimatedBuilder(
      animation: widget.model,
      builder: (context, _) {
        final model = widget.model;
        final plan = model.plan;
        final memory = plan?.memoryGb;
        return AiStart(
          title: widget.heading ? l10n.aiBrowserTitle : null,
          lines: <String>[l10n.aiBrowserPrivate],
          children: <Widget>[
            SegmentedButton<String>(
              key: const ValueKey<String>('browserModel'),
              showSelectedIcon: false,
              segments: <ButtonSegment<String>>[
                for (final name in browserTextModels)
                  ButtonSegment<String>(
                    value: name,
                    label: Text(browserModelLabel(name)),
                  ),
              ],
              selected: <String>{widget.modelName},
              onSelectionChanged:
                  model.state == BrowserModelState.loading || widget.busy
                  ? null
                  : (names) => widget.onModel(names.first),
            ),
            if (browserModelNote(model.model, l10n) case final String note)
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
          l10n.aiModelFailedHash(message),
          icon: Icons.error_outline,
        ),
        // TP-W8.4: the quota the worker checks before the first byte.
        'storage-quota' => StatusNotice.error(
          l10n.aiModelFailedStorage(message),
          icon: Icons.error_outline,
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
        if (plan != null) AiStartNote(l10n.aiBrowserKept(backend)),
      ],
    };
  }
}
