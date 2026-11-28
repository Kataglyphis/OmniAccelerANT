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

/// The browser model's notice, size, load button, progress, backend and warnings; nothing loads before the click.
class BrowserModelPanel extends StatefulWidget {
  const BrowserModelPanel({
    super.key,
    required this.model,
    required this.backend,
    required this.onExample,
    required this.busy,
  });

  final BrowserTextModel model;

  /// The saved choice; a change after a restore or in Advanced starts the model's own worker anew.
  final BrowserTextBackend backend;

  /// Sends one of [browserExamplePrompts].
  final ValueChanged<String> onExample;
  final bool busy;

  @override
  State<BrowserModelPanel> createState() => _BrowserModelPanelState();
}

class _BrowserModelPanelState extends State<BrowserModelPanel> {
  @override
  void initState() {
    super.initState();
    if (widget.model.state == BrowserModelState.unplanned) {
      widget.model.backend = widget.backend;
    }
    // After this frame, since planning notifies the page that is building this panel.
    // Only the two manifests: the size and the build show before the visitor decides.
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
                Text(l10n.aiBrowserEnglishOnly),
                if (plan != null)
                  Text(l10n.aiBrowserSize(plan.name, plan.megabytes)),
                if (plan != null && plan.lowMemory)
                  Text(
                    plan.ios
                        ? l10n.aiBrowserLowMemoryIos
                        : l10n.aiBrowserLowMemory(
                            memory == null ? '?' : '$memory',
                          ),
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                if (model.errorCode != null)
                  Text(
                    l10n.aiBrowserFailed(
                      '${model.errorCode}: ${model.errorMessage}',
                    ),
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ...switch (model.state) {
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
                    Text(l10n.aiBrowserExamples),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: <Widget>[
                        for (final prompt in browserExamplePrompts)
                          ActionChip(
                            label: Text(prompt),
                            onPressed: widget.busy
                                ? null
                                : () => widget.onExample(prompt),
                          ),
                      ],
                    ),
                  ],
                  _ => <Widget>[
                    if (backend.isNotEmpty) Text(l10n.aiBrowserRunsOn(backend)),
                    FilledButton.icon(
                      onPressed: plan == null ? null : model.load,
                      icon: const Icon(Icons.download),
                      label: Text(l10n.aiBrowserLoad(plan?.megabytes ?? 0)),
                    ),
                  ],
                },
              ],
            ),
          ),
        );
      },
    );
  }
}
