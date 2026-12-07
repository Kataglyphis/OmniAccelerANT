import 'package:anthology/Widgets/Status/status_widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/browser_text_model.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/inference/inference_backend.dart';
import 'package:omni_accelerant/src/inference/text_engine.dart';

/// English, since the small model answers in English whatever the page's language.
const List<String> browserExamplePrompts = <String>[
  'What is the capital of France?',
  'Write a haiku about a cat watching the snow.',
  'Explain in two sentences what a neural network is.',
];

/// The picker's label for a browser model's manifest name.
String browserModelLabel(String name) => switch (name) {
  'smollm2_135m_instruct_web' => 'SmolLM2-135M',
  'qwen3_0_6b' => 'Qwen3-0.6B',
  _ => name,
};

/// The build a provenance names, as the panel shows it: WebGPU with its build, or the CPU build.
String browserBackendLabel(
  InferenceProvenance? provenance,
  AppLocalizations l10n,
) {
  if (provenance == null) return '';
  return provenance.onGpu
      ? '${l10n.aiBrowserBackendWebgpu} (${provenance.build})'
      : l10n.aiBrowserBackendCpu;
}

/// The browser model's picker, notice, size, load button, progress, backend and warnings; nothing loads before the click.
class BrowserModelPanel extends StatefulWidget {
  const BrowserModelPanel({
    super.key,
    required this.model,
    required this.backend,
    required this.busy,
    this.onExample,
    this.modelName = defaultBrowserTextModel,
    this.onModel,
  });

  final BrowserTextModel model;

  /// The saved choice; a change after a restore or in Advanced starts the model's own worker anew.
  final BrowserTextBackend backend;

  /// Sends one of [browserExamplePrompts]; null shows none, as in the agent mode.
  final ValueChanged<String>? onExample;
  final bool busy;

  /// The saved choice of [browserTextModels]; a change plans that model, and the load swaps it in.
  final String modelName;

  /// Saves another pick; null shows no picker.
  final ValueChanged<String>? onModel;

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
    final theme = Theme.of(context);
    return AnimatedBuilder(
      animation: widget.model,
      builder: (context, _) {
        final model = widget.model;
        final plan = model.plan;
        final backend = browserBackendLabel(plan?.provenance, l10n);
        final memory = plan?.memoryGb;
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 6,
              children: <Widget>[
                Text(l10n.aiBrowserTitle, style: theme.textTheme.titleMedium),
                if (widget.onModel case final ValueChanged<String> pick) ...[
                  SegmentedButton<String>(
                    key: const ValueKey<String>('browserModel'),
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
                        : (names) => pick(names.first),
                  ),
                  Text(l10n.aiBrowserModelTools),
                ],
                if (model.model == defaultBrowserTextModel)
                  Text(l10n.aiBrowserEnglishOnly),
                if (plan != null)
                  Text(l10n.aiBrowserSize(plan.name, plan.megabytes)),
                if (plan != null && plan.lowMemory)
                  StatusLine(
                    tone: StatusTone.warning,
                    icon: Icons.memory,
                    text: plan.ios
                        ? l10n.aiBrowserLowMemoryIos
                        : l10n.aiBrowserLowMemory(
                            memory == null ? '?' : '$memory',
                          ),
                  ),
                if (model.errorCode != null)
                  StatusNotice.error(
                    // The native download words a failed SHA-256 check the same way.
                    switch (model.errorCode) {
                      'model-hash-mismatch' => l10n.aiModelFailedHash(
                        '${model.errorMessage}',
                      ),
                      // TP-W8.4: the quota the worker checks before the first byte.
                      'storage-quota' => l10n.aiModelFailedStorage(
                        '${model.errorMessage}',
                      ),
                      _ => l10n.aiBrowserFailed(
                        '${model.errorCode}: ${model.errorMessage}',
                      ),
                    },
                  ),
                ..._stateRows(model, plan, backend, l10n),
              ],
            ),
          ),
        );
      },
    );
  }

  /// What the model's state offers: progress while loading, examples once loaded, else the load button.
  List<Widget> _stateRows(
    BrowserTextModel model,
    TextModelPlan? plan,
    String backend,
    AppLocalizations l10n,
  ) => switch (model.state) {
    BrowserModelState.loading => <Widget>[
      LinearProgressIndicator(
        value: model.total > 0 ? model.bytes / model.total : null,
      ),
      Text(
        l10n.aiBrowserLoading(
          (model.bytes / 1000000).round(),
          (model.total / 1000000).round(),
        ),
      ),
    ],
    BrowserModelState.loaded => <Widget>[
      Text(l10n.aiBrowserLoaded(backend)),
      if (widget.onExample case final ValueChanged<String> send) ...[
        Text(l10n.aiBrowserExamples),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: <Widget>[
            for (final prompt in browserExamplePrompts)
              ActionChip(
                label: Text(prompt),
                onPressed: widget.busy ? null : () => send(prompt),
              ),
          ],
        ),
      ],
    ],
    _ => <Widget>[
      if (backend.isNotEmpty) Text(l10n.aiBrowserRunsOn(backend)),
      FilledButton.icon(
        onPressed: plan == null ? null : model.load,
        icon: const Icon(Icons.download),
        label: Text(l10n.aiBrowserLoad(plan?.megabytes ?? 0)),
      ),
    ],
  };
}
