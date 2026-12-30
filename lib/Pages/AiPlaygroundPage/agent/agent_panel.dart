import 'dart:async';

import 'package:anthology/Widgets/Chat/agent_run_view.dart';
import 'package:anthology/Widgets/Chat/chat_panel.dart';
import 'package:anthology/Widgets/Status/status_widgets.dart';
import 'package:anthology/Widgets/stage_start.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/agent/agent_acts.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/agent/agent_session.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_page_frame.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/answer_source.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/playground_settings.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/l10n/shared_words.dart';
import 'package:omni_accelerant/src/rust/api/agent.dart';
import 'package:omni_accelerant/src/rust/api/text.dart';

/// Questions to try with the agent, in the page's language; each asks for a tool.
List<String> agentExamplePrompts(AppLocalizations l10n) => <String>[
  l10n.aiAgentExampleCamera,
  l10n.aiAgentExampleSeen,
];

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
  AnswerSource? answeredBy;

  /// What [session] was asked.
  String question = '';
  bool running = false;

  /// The live host is made on first use: it asks the core what this target runs.
  late final AgentActHost host = _host ?? LiveAgentActHost();

  void run(String prompt, AnswerSource source, PlaygroundSettings settings) {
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

/// Whether [run] is over with an answer and called no tool, so that nothing stands behind the answer.
bool answeredUnchecked(AgentTranscript run) =>
    !run.running &&
    run.steps.any((step) => step.text.toString().trim().isNotEmpty) &&
    run.steps.every((step) => step.calls.isEmpty);

/// A run's steps, how it ended, and between the two the note on an answer that no tool stands behind.
class AgentRun extends StatelessWidget {
  const AgentRun({super.key, required this.session});

  final AgentSession session;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: session.transcript,
    builder: (context, _) {
      final AgentTranscript run = session.transcript;
      final AgentFailed? failure = run.failure;
      final AgentFinish? finish = run.finish;
      return ListView(
        padding: const EdgeInsets.all(12),
        children: <Widget>[
          for (final step in run.steps)
            AgentStepTile(
              step: step,
              onApprove: session.approve,
              onDeny: session.deny,
            ),
          if (answeredUnchecked(run))
            StatusNotice(
              tone: StatusTone.neutral,
              icon: Icons.info_outline,
              lines: <String>[
                AppLocalizations.of(context)!.aiAgentNothingLookedUp,
              ],
            ),
          if (failure != null) AgentFailureLine(failure: failure),
          if (finish != null) AgentFinishLine(finish: finish),
        ],
      );
    },
  );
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
    this.extras,
  });

  final AgentModeController controller;

  /// The model the next run uses.
  final AnswerSource source;
  final PlaygroundSettings settings;

  /// What stands in the run's place before the first question.
  final Widget start;

  /// Why nothing can answer yet; the field is then closed and shows it.
  final String? closed;

  final ChatInputExtras? extras;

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
          extras: extras,
          child: session == null
              ? ChatStart(child: start)
              : _run(context, session),
        ),
      );
    },
  );

  Widget _run(BuildContext context, BridgeAgentSession session) {
    final l10n = AppLocalizations.of(context)!;
    final AnswerSource? answered = controller.answeredBy;
    final Widget asked = Padding(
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
              l10n.shared.aiAgentAnsweredBy(answerSourceLabel(l10n, answered)),
              key: const ValueKey<String>('agentAnsweredBy'),
              style: Theme.of(context).textTheme.bodySmall,
            ),
        ],
      ),
    );
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints room) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // In a low card the question scrolls by itself, so the run keeps the other half.
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: room.maxHeight / 2),
            child: SingleChildScrollView(primary: false, child: asked),
          ),
          Expanded(child: AgentRun(session: session)),
        ],
      ),
    );
  }
}
