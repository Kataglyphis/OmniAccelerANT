import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:anthology/Widgets/Chat/agent_event.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/agent/agent_acts.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/agent/agent_session.dart';
import 'package:omni_accelerant/Pages/StreamPage/webcam_control.dart';
import 'package:omni_accelerant/src/rust/api/agent.dart';
import 'package:omni_accelerant/src/rust/api/text.dart';

import 'support/platform.dart';
import 'support/rust_lib.dart';

final String _tinyModel = () {
  const define = String.fromEnvironment('KATAGLYPHIS_TINY_MODEL_DIR');
  return define.isNotEmpty
      ? define
      : Platform.environment['KATAGLYPHIS_TINY_MODEL_DIR'] ?? '';
}();

/// One streamed reply of an OpenAI-compatible server.
String _sse(Map<String, Object?> delta, String finish) =>
    'data: ${jsonEncode(<String, Object?>{
      'choices': <Object?>[
        <String, Object?>{'delta': delta, 'finish_reason': finish},
      ],
    })}\n\ndata: [DONE]\n\n';

String _call(String id, String name, String arguments) =>
    _sse(<String, Object?>{
      'tool_calls': <Object?>[
        <String, Object?>{
          'index': 0,
          'id': id,
          'type': 'function',
          'function': <String, Object?>{'name': name, 'arguments': arguments},
        },
      ],
    }, 'tool_calls');

/// Answers each request with the next turn and keeps every request body.
Future<(HttpServer, List<Map<String, Object?>>)> _scripted(
  List<String> turns,
) async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  final asked = <Map<String, Object?>>[];
  server.listen((request) async {
    asked.add(
      jsonDecode(await utf8.decodeStream(request)) as Map<String, Object?>,
    );
    final body = utf8.encode(
      turns[(asked.length - 1).clamp(0, turns.length - 1)],
    );
    request.response
      ..headers.contentType = ContentType('text', 'event-stream')
      ..contentLength = body.length
      ..add(body);
    await request.response.close();
  });
  return (server, asked);
}

/// The live acts, recording which reached the app.
class _Recording extends LiveAgentActHost {
  _Recording(WebcamControl webcam) : super(webcam: webcam);

  final List<String> did = <String>[];

  @override
  void setThreshold(double threshold) {
    did.add('set_detection_threshold');
    super.setThreshold(threshold);
  }

  @override
  void clearDetectionHistory() {
    did.add('clear_detection_history');
    super.clearDetectionHistory();
  }
}

/// What a run showed: each call by name with its kind, each result's ok, and how it ended.
typedef _Run = ({
  List<String> calls,
  List<bool> results,
  List<String> contents,
  AgentFinish? finish,
  String? failure,
});

/// Drives [session] to its end, approving or denying each act as [decide] says by its name.
Future<_Run> _drive(
  BridgeAgentSession session,
  bool Function(String name) decide,
) async {
  final calls = <String>[];
  final names = <String, String>{};
  final results = <bool>[];
  final contents = <String>[];
  AgentFinish? finish;
  String? failure;
  await for (final event in session.events.timeout(
    const Duration(minutes: 2),
  )) {
    switch (event) {
      case AgentToolCall(:final callId, :final name, :final needsApproval):
        calls.add('$name ${needsApproval ? 'act' : 'read'}');
        names[callId] = name;
      case AgentApprovalNeeded(:final callId):
        final name = names[callId]!;
        if (decide(name)) {
          unawaited(session.approve(callId));
        } else {
          unawaited(session.deny(callId, reason: 'the user keeps it'));
        }
      case AgentToolResult(:final ok, :final contentJson, :final error):
        results.add(ok);
        contents.add(error ?? contentJson);
      case AgentDone(finish: final f):
        finish = f;
      case AgentFailed(:final failureKind, :final message):
        failure = '$failureKind: $message';
      default:
    }
  }
  return (
    calls: calls,
    results: results,
    contents: contents,
    finish: finish,
    failure: failure,
  );
}

TextMessage _user(String text) =>
    TextMessage(role: 'user', content: text, toolCalls: const <TextToolCall>[]);

/// OxidANT's agent loop in the app process: its Rust read tools, the app's acts behind approval.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await initRustLibOnce();
  });

  test('the agent runs the fixed tool sequence: a read answered in Rust, an approved act, a denied act, then words', () async {
    // The model's turns in order; a reordered script fails the expectations below.
    final (server, asked) = await _scripted(<String>[
      _call('r1', 'webcam_status', '{}'),
      _call('a1', 'set_detection_threshold', '{"threshold":0.4}'),
      _call('a2', 'clear_detection_history', '{}'),
      _sse(<String, Object?>{'content': 'Threshold set.'}, 'stop'),
    ]);
    addTearDown(() => server.close(force: true));
    final webcam = WebcamControl()..remember(scoreThreshold: 0.25);
    final host = _Recording(webcam);
    final session = BridgeAgentSession(
      acts: agentActs(host),
      source: TextSource(
        provider: 'cpu',
        baseUrl: 'http://127.0.0.1:${server.port}',
        model: 'scripted',
      ),
      messages: <TextMessage>[_user('lower the threshold, keep the history')],
      options: agentDefaultOptions(),
    );
    expect(
      session.offered,
      containsAll(<String>[
        'start_camera',
        'stop_camera',
        'set_detection_classes',
        'set_detection_threshold',
        'clear_detection_history',
      ]),
    );
    expect(
      agentClearDetectionHistoryTool().name,
      'clear_detection_history',
      reason: 'the app registers the act by the name OxidANT gives it',
    );
    final run = await _drive(
      session,
      (name) => name == 'set_detection_threshold',
    );
    expect(run.failure, isNull);
    expect(run.calls, <String>[
      'webcam_status read',
      'set_detection_threshold act',
      'clear_detection_history act',
    ]);
    expect(run.results, <bool>[true, true, false]);
    expect(jsonDecode(run.contents[0]), containsPair('available', true));
    expect(run.contents[2], contains('the user keeps it'));
    expect(host.did, <String>['set_detection_threshold']);
    expect(webcam.scoreThreshold, 0.4);
    expect(session.ran, <String>['set_detection_threshold']);
    expect(
      (run.finish, session.answer.toString()),
      (AgentFinish.stop, 'Threshold set.'),
    );
    // Each turn sent the model the results before it, in order.
    expect(asked, hasLength(4));
    List<Object?> answered(Map<String, Object?> body) => <Object?>[
      for (final m
          in (body['messages']! as List<Object?>).cast<Map<String, Object?>>())
        if (m['role'] == 'tool') m['tool_call_id'],
    ];
    expect(answered(asked[3]), <String>['r1', 'a1', 'a2']);
    final offered = <Object?>[
      for (final t in asked[0]['tools']! as List<Object?>)
        ((t! as Map<String, Object?>)['function']!
            as Map<String, Object?>)['name'],
    ];
    expect(
      offered,
      containsAll(<String>[
        'webcam_status',
        'detection_history',
        'set_detection_threshold',
      ]),
    );
  });

  test(
    'the tiny model calls the forced read tool each step until the step budget ends the run',
    () async {
      expect(_tinyModel, isNotEmpty, reason: 'the lane passes it');
      final defaults = agentDefaultOptions();
      final g = defaults.generation;
      final session = BridgeAgentSession(
        acts: agentActs(_Recording(WebcamControl())),
        source: TextSource(modelDir: _tinyModel, provider: 'cpu'),
        messages: <TextMessage>[_user('abc')],
        options: AgentRunOptions(
          maxSteps: 2,
          maxTokens: defaults.maxTokens,
          maxMillis: defaults.maxMillis,
          toolTimeoutMillis: defaults.toolTimeoutMillis,
          generation: TextOptions(
            maxNewTokens: 48,
            temperature: 0,
            topP: 1,
            topK: g.topK,
            stop: const <String>[],
            tools: const <TextTool>[],
            toolChoice: TextToolChoice.function,
            toolChoiceName: 'webcam_status',
          ),
        ),
      );
      final run = await _drive(session, (_) => false);
      expect(run.failure, isNull);
      expect(run.calls, <String>['webcam_status read', 'webcam_status read']);
      expect(run.results, <bool>[true, true]);
      expect(jsonDecode(run.contents[0]), containsPair('available', true));
      expect(run.finish, AgentFinish.budget);
      expect(session.ran, isEmpty, reason: 'no act was offered a decision');
    },
    skip: isArm64Windows()
        ? 'llguidance is not linked on Windows arm64 yet (hub LAI-H2)'
        : false,
  );
}
