import 'dart:async';

import 'package:anthology/Widgets/stage_start.dart';
import 'package:anthology/Widgets/Chat/agent_run_view.dart';
import 'package:anthology/Widgets/Chat/chat_panel.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/agent/agent_acts.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/agent/agent_session.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_page_frame.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/browser_model_panel.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/browser_text_model.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/native_model_store.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/playground_settings.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/l10n/shared_words.dart';
import 'package:omni_accelerant/src/rust/api/agent.dart';
import 'package:omni_accelerant/src/rust/api/text.dart';

/// The agent's local models in the order tried: the catalog lists `-dml` only on Windows.
const List<String> agentLocalModels = <String>[
  'qwen3_0_6b-dml',
  'qwen3_0_6b-cpu',
];

/// English, since the small models answer in English whatever the page's language; each asks for a tool.
const List<String> agentExamplePrompts = <String>[
  'Is the camera running?',
  'What did the detector see last?',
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

/// [source] in words: its model by name, or the endpoint of [settings] by its address.
String agentSourceLabel(
  AppLocalizations l10n,
  AgentSource source,
  PlaygroundSettings settings,
) => switch (source.localModel) {
  final String name when source.inBrowser => l10n.aiAgentBrowser(
    browserModelLabel(name),
  ),
  final String name => l10n.aiAgentLocal(name),
  null => l10n.shared.aiAgentEndpoint(settings.baseUrl, settings.model),
};

/// One agent run after another: the session the view shows, what it was asked and which model answers it.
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

  /// What [session] was asked.
  String question = '';
  bool running = false;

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
    question = prompt.trim();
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

  /// Ends the run and goes back to the start.
  void clear() {
    unawaited(session?.close());
    session = null;
    answeredBy = null;
    question = '';
    running = false;
    notifyListeners();
  }

  @override
  void dispose() {
    unawaited(session?.close());
    super.dispose();
  }
}

/// What the agent does and which model would answer it, above whatever the page still has to load.
class AgentIntro extends StatelessWidget {
  const AgentIntro({super.key, required this.controller});

  final AgentModeController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return StageStart(
      title: l10n.shared.aiAgentPrompt,
      lines: <String>[
        controller.host.observantAvailable
            ? '${l10n.shared.aiAgentNote} ${l10n.aiAgentObservantNote}'
            : l10n.shared.aiAgentNote,
      ],
    );
  }
}

/// The agent mode in the chat's frame: the question's field, and above it the run with Approve and Deny.
class AgentPanel extends StatelessWidget {
  const AgentPanel({
    super.key,
    required this.controller,
    required this.source,
    required this.settings,
    required this.start,
    this.closed,
  });

  final AgentModeController controller;

  /// The model the next run uses.
  final AgentSource source;
  final PlaygroundSettings settings;

  /// What stands in the run's place before the first question.
  final Widget start;

  /// Why nothing can answer yet; the field is then closed and shows it.
  final String? closed;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) {
      final BridgeAgentSession? session = controller.session;
      return ConversationCard(
        child: ChatFrame(
          onSend: (String text) => controller.run(text, source, settings),
          onStop: session?.stop,
          busy: controller.running,
          closed: closed,
          child: session == null
              ? ChatStart(child: start)
              : _run(context, session),
        ),
      );
    },
  );

  Widget _run(BuildContext context, BridgeAgentSession session) {
    final l10n = AppLocalizations.of(context)!;
    final AgentSource? answered = controller.answeredBy;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: <Widget>[
              Text(
                controller.question,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              if (answered != null)
                Text(
                  l10n.shared.aiAgentAnsweredBy(
                    agentSourceLabel(l10n, answered, settings),
                  ),
                  key: const ValueKey<String>('agentAnsweredBy'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
            ],
          ),
        ),
        Expanded(child: AgentRunView(session: session, stopInList: false)),
      ],
    );
  }
}
