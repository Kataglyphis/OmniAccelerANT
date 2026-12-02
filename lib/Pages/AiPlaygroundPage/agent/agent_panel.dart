import 'dart:async';

import 'package:anthology/Widgets/Chat/agent_run_view.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/agent/agent_acts.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/agent/agent_session.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/browser_model_panel.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/browser_text_model.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/native_model_store.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/playground_settings.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/rust/api/agent.dart';
import 'package:omni_accelerant/src/rust/api/text.dart';

/// The agent's local models in the order tried: the catalog lists `-dml` only on Windows.
const List<String> agentLocalModels = <String>[
  'qwen3_0_6b-dml',
  'qwen3_0_6b-cpu',
];

/// Who answers a run: an unpacked Qwen3-0.6B, the browser's model, or the configured endpoint.
typedef AgentSource = ({TextSource source, String? localModel, bool inBrowser});

/// The local model first, when it is unpacked and this build runs one; otherwise the playground's endpoint.
/// The web build runs the loop in its worker, on [browser]'s model once it is loaded.
AgentSource agentSource(
  PlaygroundSettings settings,
  NativeModelStore? models, {
  required bool localAvailable,
  BrowserTextModel? browser,
}) {
  if (browser != null && browser.loaded) {
    return (
      source: const TextSource(provider: 'cpu'),
      localModel: browser.model,
      inBrowser: true,
    );
  }
  if (localAvailable && models != null) {
    for (final name in agentLocalModels) {
      final entry = models.catalog.where((m) => m.name == name);
      final dir = entry.isEmpty ? null : models.installed[entry.single.file];
      if (dir != null) {
        return (
          source: TextSource(
            modelDir: dir,
            provider: name.endsWith('-dml') ? 'dml' : 'cpu',
          ),
          localModel: name,
          inBrowser: false,
        );
      }
    }
  }
  final endpoint = settings.copyWith(kind: PlaygroundSourceKind.endpoint);
  return (source: endpoint.source(), localModel: null, inBrowser: false);
}

/// One agent run after another: the session the view shows and which model answers it.
class AgentModeController extends ChangeNotifier {
  AgentModeController({
    AgentActHost? actHost,
    this.bridge = const RustAgentBridge(),
    AgentRunOptions Function()? defaults,
  }) : _host = actHost,
       _defaults = defaults ?? agentDefaultOptions;

  final AgentBridge bridge;
  final AgentActHost? _host;
  final AgentRunOptions Function() _defaults;

  BridgeAgentSession? session;
  AgentSource? answeredBy;
  bool running = false;

  /// The page shows the agent instead of the chat.
  bool shown = false;

  void show(bool agent) {
    shown = agent;
    notifyListeners();
  }

  /// The live host is made on first use: it asks the core what this target runs.
  late final AgentActHost host = _host ?? LiveAgentActHost();

  void run(String prompt, AgentSource source, PlaygroundSettings settings) {
    if (running || prompt.trim().isEmpty) return;
    unawaited(session?.close());
    final next = BridgeAgentSession(
      acts: agentActs(host),
      source: source.source,
      messages: <TextMessage>[
        if (settings.systemPrompt.isNotEmpty)
          TextMessage(
            role: 'system',
            content: settings.systemPrompt,
            toolCalls: const <TextToolCall>[],
          ),
        TextMessage(
          role: 'user',
          content: prompt.trim(),
          toolCalls: const <TextToolCall>[],
        ),
      ],
      options: _defaults(),
      bridge: bridge,
    );
    session = next;
    answeredBy = source;
    running = true;
    notifyListeners();
    unawaited(
      next.finished.then((_) {
        if (!identical(session, next)) return;
        running = false;
        notifyListeners();
      }),
    );
  }

  @override
  void dispose() {
    unawaited(session?.close());
    super.dispose();
  }
}

/// The agent mode: a question, which model answers it, and ANThology's run view with Approve and Deny.
class AgentPanel extends StatefulWidget {
  const AgentPanel({
    super.key,
    required this.controller,
    required this.source,
    required this.settings,
    this.canRun = true,
  });

  final AgentModeController controller;

  /// False while nothing could answer: no browser model loaded and no endpoint set.
  final bool canRun;

  /// The model the next run uses.
  final AgentSource source;
  final PlaygroundSettings settings;

  @override
  State<AgentPanel> createState() => _AgentPanelState();
}

class _AgentPanelState extends State<AgentPanel> {
  final TextEditingController _prompt = TextEditingController();

  @override
  void dispose() {
    _prompt.dispose();
    super.dispose();
  }

  void _run() =>
      widget.controller.run(_prompt.text, widget.source, widget.settings);

  String _who(AppLocalizations l10n, AgentSource source) =>
      switch (source.localModel) {
        final String name when source.inBrowser => l10n.aiAgentBrowser(
          browserModelLabel(name),
        ),
        final String name => l10n.aiAgentLocal(name),
        null => l10n.aiAgentEndpoint(
          widget.settings.baseUrl,
          widget.settings.model,
        ),
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final controller = widget.controller;
        final session = controller.session;
        final answered = controller.answeredBy;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: <Widget>[
            Text(l10n.aiAgentNote),
            if (controller.host.observantAvailable)
              Text(l10n.aiAgentObservantNote),
            Text(
              _who(l10n, widget.source),
              key: const ValueKey<String>('agentNextSource'),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            TextField(
              key: const ValueKey<String>('agentPrompt'),
              controller: _prompt,
              decoration: InputDecoration(
                labelText: l10n.aiAgentPrompt,
                border: const OutlineInputBorder(),
              ),
              onSubmitted: (_) => _run(),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                key: const ValueKey<String>('agentRun'),
                onPressed: controller.running || !widget.canRun ? null : _run,
                icon: const Icon(Icons.play_arrow),
                label: Text(l10n.aiAgentRun),
              ),
            ),
            if (answered != null)
              Text(
                l10n.aiAgentAnsweredBy(_who(l10n, answered)),
                key: const ValueKey<String>('agentAnsweredBy'),
              ),
            if (session != null)
              // The run view scrolls itself, and the page around it scrolls too.
              SizedBox(
                height: 520,
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: AgentRunView(session: session),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
