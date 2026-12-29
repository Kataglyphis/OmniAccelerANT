import 'dart:async';
import 'dart:convert';

import 'package:anthology/Widgets/Chat/agent_event.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/agent/agent_acts.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/agent/agent_session.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/native_model_store.dart';
import 'package:omni_accelerant/Pages/StreamPage/webcam_control.dart';
import 'package:omni_accelerant/src/rust/api/agent.dart';
import 'package:omni_accelerant/src/rust/api/text.dart';

/// ModelANT's tool-calling-v1 case `weather-in-paris`: the right tool and argument beside a wrong tool.
const String agentCheckQuestion = 'What is the weather in Paris right now?';
const List<TextTool> agentCheckTools = <TextTool>[
  TextTool(
    name: 'get_weather',
    description: 'Get the current weather in a city.',
    parameters: '{"type":"object","properties":{"city":{"type":"string","description":"The city\'s name"}},"required":["city"]}',
    acts: false,
  ),
  TextTool(
    name: 'set_thermostat',
    description: 'Set the home thermostat to a temperature.',
    parameters: '{"type":"object","properties":{"celsius":{"type":"number","description":"The target temperature in degrees Celsius"}},"required":["celsius"]}',
    acts: false,
  ),
];
const String agentCheckToolCall = 'get_weather {"city":"Paris"}';

/// What the agent is asked, and the act that must reach the app.
const String agentCheckTask = 'Set the detection threshold to 0.4.';
const String agentCheckAct = 'set_detection_threshold';
const double agentCheckThreshold = 0.4;

/// The catalog's Qwen3 for [provider]: DirectML needs an export of its own, the other cards run the CPU's.
String agentCheckModel(String provider) =>
    provider == 'dml' ? 'qwen3_0_6b-dml' : 'qwen3_0_6b-cpu';

/// Downloads [name] from the catalog into [root], or finds it there; returns its directory.
Future<String> downloadCheckModel(String root, String name) async {
  final NativeModelStore models = NativeModelStore(root: () async => root);
  try {
    await models.load();
    final model = models.catalog.where((m) => m.name == name).firstOrNull;
    return models.installed[model?.file] ??
        (model == null ? null : await models.download(model)) ??
        (throw StateError(
          'no $name: ${models.failure?.message ?? models.error}',
        ));
  } finally {
    models.dispose();
  }
}

/// The calls of one greedy turn over [agentCheckTools], as `name arguments`.
Future<String> runToolCallCheck(TextSource source) async {
  final TextEvent done = await textGenerate(
    source: source,
    messages: const <TextMessage>[
      TextMessage(
        role: 'user',
        content: agentCheckQuestion,
        toolCalls: <TextToolCall>[],
      ),
    ],
    options: const TextOptions(
      tools: agentCheckTools,
      toolChoice: TextToolChoice.auto,
      maxNewTokens: 256,
      temperature: 0,
      topP: 1,
      topK: 50,
      stop: <String>[],
    ),
  ).last;
  if (done.kind == TextEventKind.failed) {
    throw StateError('${done.failure?.kind.name}: ${done.failure?.message}');
  }
  return done.toolCalls
      .map((c) => '${c.name} ${jsonEncode(jsonDecode(c.arguments))}')
      .join('; ');
}

/// Lets the model act on the app through the agent loop, with every act approved; returns the acts that ran and the
/// app's threshold after them.
Future<({List<String> ran, double threshold})> runAgentCheck(
  TextSource source,
) async {
  final WebcamControl webcam = WebcamControl();
  final AgentRunOptions defaults = agentDefaultOptions();
  final TextOptions g = defaults.generation;
  final BridgeAgentSession session = BridgeAgentSession(
    acts: agentActs(LiveAgentActHost(webcam: webcam)),
    source: source,
    messages: const <TextMessage>[
      TextMessage(
        role: 'user',
        content: agentCheckTask,
        toolCalls: <TextToolCall>[],
      ),
    ],
    options: AgentRunOptions(
      maxSteps: defaults.maxSteps,
      maxTokens: defaults.maxTokens,
      maxMillis: defaults.maxMillis,
      toolTimeoutMillis: defaults.toolTimeoutMillis,
      generation: TextOptions(
        maxNewTokens: g.maxNewTokens,
        temperature: 0,
        topP: 1,
        topK: g.topK,
        stop: g.stop,
        tools: g.tools,
        toolChoice: g.toolChoice,
      ),
    ),
  );
  AgentFinish? finish;
  await for (final AgentEvent event in session.events) {
    switch (event) {
      case AgentApprovalNeeded(:final callId):
        unawaited(session.approve(callId));
      case AgentDone(finish: final f):
        finish = f;
      case AgentFailed(:final failureKind, :final message):
        throw StateError('$failureKind: $message');
      default:
    }
  }
  if (finish != AgentFinish.stop) {
    throw StateError('the agent ended with ${finish?.name}, not with words');
  }
  return (ran: session.ran, threshold: webcam.scoreThreshold);
}

/// `--agent-check MODELS PROVIDER REPORT`: the exit message and code. The GPU receipt reads the downloaded model, its
/// tool call and the act it ran from the report.
Future<(String, int)> agentCheckCommand(
  List<String> args, {
  required Future<void> Function() init,
  required void Function(String path, Map<String, Object?> report) writeReport,
  Future<String> Function(String root, String name) download =
      downloadCheckModel,
  Future<String> Function(TextSource source) toolCall = runToolCallCheck,
  Future<({List<String> ran, double threshold})> Function(TextSource source)
      agent =
      runAgentCheck,
}) async {
  final String provider = args[2];
  final String model = agentCheckModel(provider);
  String? called;
  ({List<String> ran, double threshold})? acted;
  Object? failure;
  try {
    await init();
    final TextSource source = TextSource(
      modelDir: await download(args[1], model),
      provider: provider,
    );
    called = await toolCall(source);
    acted = await agent(source);
  } catch (error) {
    failure = error;
  }
  writeReport(args[3], <String, Object?>{
    'provider': provider,
    'model': model,
    'tool_call': called,
    'acts': acted?.ran,
    'threshold': acted?.threshold,
    'error': failure?.toString(),
  });
  if (failure != null) return ('Agent check failed: $failure', 1);
  return (
    'Agent check: $model on $provider called "$called", "$agentCheckToolCall" required; '
        'its agent ran ${acted!.ran} and left the threshold at ${acted.threshold}, '
        '[$agentCheckAct] and $agentCheckThreshold required.',
    called == agentCheckToolCall &&
            acted.ran.length == 1 &&
            acted.ran.single == agentCheckAct &&
            acted.threshold == agentCheckThreshold
        ? 0
        : 1,
  );
}
