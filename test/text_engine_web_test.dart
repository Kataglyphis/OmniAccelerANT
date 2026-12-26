@TestOn('browser')
library;

import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';

import 'package:flutter_test/flutter_test.dart';
import 'package:web/web.dart' as web;

import 'package:omni_accelerant/src/inference/text_engine.dart';
import 'package:omni_accelerant/src/inference/text_engine_web.dart';
import 'package:omni_accelerant/src/rust/api/agent.dart';
import 'package:omni_accelerant/src/rust/api/text.dart';

/// A real module worker running [script], from a Blob URL, so the binding meets a browser's Worker.
web.Worker Function() _worker(String script) => () {
  final blob = web.Blob(
    <JSAny>[script.toJS].toJS,
    web.BlobPropertyBag(type: 'text/javascript'),
  );
  return web.Worker(
    web.URL.createObjectURL(blob).toJS,
    web.WorkerOptions(type: 'module'),
  );
};

/// The inference worker's text protocol in miniature: progress before the load's answer, three pieces, an endpoint's
/// answer and cancel.
const String _fake = '''
let cancelled = null;
let agentRun = null;
const send = (m) => postMessage(JSON.stringify(m));
onmessage = async (event) => {
  const m = JSON.parse(event.data);
  const text = { name: 'tiny', bytes: 2000000, files: 4 };
  const provenance = { build: 'cpu', provider: 'wasm', reason: 'no-adapter' };
  if (m.op === 'planText') send({ id: m.id, ok: true, provenance, text, device: { memory_gb: 8, ios: false }, backend: m.backend });
  if (m.op === 'loadText') {
    send({ id: m.id, done: false, progress: { bytes: 1000000, total: 2000000 } });
    send({ id: m.id, ok: true, provenance, text, device: { memory_gb: 8, ios: false } });
  }
  if (m.op === 'cancel') {
    cancelled = m.target;
    send({ id: m.id, ok: true, cancelled: true });
    if (m.target === agentRun) {
      send({ id: agentRun, done: false, event: { kind: 'done', finish: 'cancelled' } });
      send({ id: agentRun, ok: true, done: true });
    }
  }
  if (m.op === 'agent' && m.endpoint) {
    send({ id: m.id, done: false, event: { kind: 'piece', text: JSON.stringify(m.endpoint) } });
    send({ id: m.id, ok: true, done: true, answered_by: 'endpoint' });
    return;
  }
  if (m.op === 'agent') {
    agentRun = m.id;
    const act = m.tools.find((t) => t.acts);
    send({ id: m.id, done: false, event: { kind: 'tool_call', call_id: 'c1', name: act.function.name, arguments_json: '{}', needs_approval: true } });
    send({ id: m.id, done: false, event: { kind: 'approval_needed', call_id: 'c1' } });
  }
  if (m.op === 'agentDecide' && m.target === agentRun) {
    send({ id: m.id, ok: true, decided: true });
    if (m.decision === 'result') {
      send({ id: agentRun, done: false, event: { kind: 'tool_result', call_id: m.call_id, ok: m.ok, content_json: m.content } });
      send({ id: agentRun, done: false, event: { kind: 'done', finish: 'stop' } });
      send({ id: agentRun, ok: true, done: true });
    }
  }
  if (m.op === 'agent' && m.messages.length === 0) send({ id: m.id, ok: false, done: true, error: { code: 'invalid_options', message: 'no messages' } });
  if (m.op === 'generate' && m.endpoint) {
    const { op, id, ...asked } = m;
    send({ id, done: false, text: JSON.stringify(asked) });
    send({ id, ok: true, done: true, answered_by: 'endpoint', model: m.endpoint.model, stop_reason: 'length', tool_calls: [], thinking: 'hm', thinking_chars: 9,
      prompt_tokens: 7, completion_tokens: 3, time_to_first_token_ms: 12.5, decode_tokens_per_s: 40.5 });
    return;
  }
  if (m.op === 'generate') {
    if (m.options.json_schema) { send({ id: m.id, ok: false, done: true, error: { code: 'json_schema_unsupported', message: 'no grammar' } }); return; }
    for (const piece of ['de', 'f', 'g']) {
      await new Promise((r) => setTimeout(r, 30));
      if (cancelled === m.id) break;
      send({ id: m.id, done: false, token: 1, text: piece + '|' + m.messages[0].content + '|' + m.options.max_new_tokens });
    }
    send({ id: m.id, ok: true, done: true, stop_reason: cancelled === m.id ? 'cancelled' : 'length', completion_tokens: 3 });
  }
};
''';

/// A worker that misses one of its files.
const String _broken = '''
onmessage = (event) => postMessage(JSON.stringify({ id: JSON.parse(event.data).id, ok: false, done: true, error: { code: 'part-missing', message: 'x.mjs' } }));
''';

const _options = TextOptions(
  tools: <TextTool>[],
  toolChoice: TextToolChoice.auto,
  maxNewTokens: 4,
  temperature: 0,
  topP: 1,
  topK: 50,
  stop: <String>[],
);
const _act = TextTool(
  name: 'set_observant_settings',
  description: 'a',
  parameters: '{}',
  acts: true,
);
const _messages = <TextMessage>[
  TextMessage(toolCalls: <TextToolCall>[], role: 'user', content: 'abc'),
];
final _budget = AgentRunOptions(
  maxSteps: 2,
  maxTokens: 64,
  maxMillis: BigInt.from(1000),
  toolTimeoutMillis: BigInt.from(500),
  generation: _options,
);

void main() {
  test('plan and load answer with the model and the build; the load reports its progress first', () async {
    final engine = WebTextEngine(createWorker: _worker(_fake));
    addTearDown(engine.dispose);
    final plan = await engine.plan(BrowserTextBackend.cpu);
    expect(
      (plan.ok, plan.plan!.name, plan.plan!.provenance!.build),
      (true, 'tiny', 'cpu'),
    );
    final progress = <(int, int)>[];
    final loaded = await engine.load(
      BrowserTextBackend.cpu,
      (b, t) => progress.add((b, t)),
    );
    expect(loaded.ok, isTrue);
    expect(progress, <(int, int)>[(1000000, 2000000)]);
  });

  test('a generate streams each piece with the messages and options it sent, then done', () async {
    final engine = WebTextEngine(createWorker: _worker(_fake));
    addTearDown(engine.dispose);
    final events = await engine.generate(_messages, _options).toList();
    expect(events.map((e) => e.text).take(3), <String>[
      'de|abc|4',
      'f|abc|4',
      'g|abc|4',
    ]);
    expect(
      (events.last.kind, events.last.finishReason),
      (TextEventKind.done, TextFinishReason.length),
    );
  });

  test('an endpoint goes along with the messages and every option, and its figures come back', () async {
    final engine = WebTextEngine(createWorker: _worker(_fake));
    addTearDown(engine.dispose);
    const options = TextOptions(
      tools: <TextTool>[],
      toolChoice: TextToolChoice.auto,
      maxNewTokens: 4,
      temperature: 0.7,
      topP: 0.9,
      topK: 50,
      seed: 42,
      jsonSchema: '{"type":"object"}',
      stop: <String>['END'],
    );
    final events = await engine
        .generate(
          _messages,
          options,
          endpoint: (url: 'http://e:1', model: 'm', apiKey: 'k'),
        )
        .toList();
    expect(jsonDecode(events.first.text!), <String, Object?>{
      'messages': <Object?>[
        <String, Object?>{'role': 'user', 'content': 'abc'},
      ],
      'options': <String, Object?>{
        'max_new_tokens': 4,
        'temperature': 0.7,
        'top_p': 0.9,
        'top_k': 50,
        'seed': 42,
        'json_schema': '{"type":"object"}',
        'stop': <Object?>['END'],
      },
      'endpoint': <String, Object?>{
        'url': 'http://e:1',
        'model': 'm',
        'apiKey': 'k',
      },
    });
    final done = events.last;
    expect(
      (
        done.finishReason,
        done.promptTokens,
        done.completionTokens,
        done.timeToFirstTokenMs,
        done.decodeTokensPerSecond,
      ),
      (TextFinishReason.length, 7, 3, 12.5, 40.5),
    );
    expect((done.thinking, done.thinkingChars), ('hm', 9));
  });

  test('cancel names the running generate, which ends cancelled; the next answer is read as usual', () async {
    var made = 0;
    final engine = WebTextEngine(
      createWorker: () {
        made++;
        return _worker(_fake)();
      },
    );
    addTearDown(engine.dispose);
    final events = <TextEvent>[];
    final done = engine.generate(_messages, _options).forEach((e) {
      events.add(e);
      if (e.kind == TextEventKind.piece) engine.cancel();
    });
    await done;
    expect(events.last.finishReason, TextFinishReason.cancelled);
    expect(
      events.where((e) => e.kind == TextEventKind.piece).length,
      lessThan(3),
    );
    final next = await engine.generate(_messages, _options).toList();
    expect(next, hasLength(4));
    expect(next.last.finishReason, TextFinishReason.length);
    expect(made, 1, reason: 'a worker that answers keeps its loaded model');
  });

  test('a chat answer and an agent run stop each on its own', () async {
    final engine = WebTextEngine(createWorker: _worker(_fake));
    addTearDown(engine.dispose);
    final answer = engine.generate(_messages, _options).toList();
    final run = await engine
        .runAgent(_messages, const <TextTool>[_act], _budget)
        .map((e) {
          if (e.kind == AgentEventKind.approvalNeeded) engine.cancelAgent();
          return e;
        })
        .toList();
    expect(run.last.finish, 'cancelled');
    expect((await answer).last.finishReason, TextFinishReason.length);
    var ended = false;
    final waiting = engine
        .runAgent(_messages, const <TextTool>[_act], _budget)
        .toList()
        .whenComplete(() => ended = true);
    final stopped = await engine.generate(_messages, _options).map((e) {
      engine.cancel();
      return e;
    }).toList();
    expect(stopped.last.finishReason, TextFinishReason.cancelled);
    engine.cancel();
    // The worker answers in order, so after this the Stop above has had its effect.
    await engine.plan(BrowserTextBackend.cpu);
    expect(
      ended,
      isFalse,
      reason: "with no answer left, the chat's Stop ends nothing",
    );
    engine.cancelAgent();
    expect((await waiting).map((e) => e.kind), <AgentEventKind>[
      AgentEventKind.toolCall,
      AgentEventKind.approvalNeeded,
      AgentEventKind.done,
    ]);
  });

  test('a Stop ends a step whose worker never came, and the next question gets a new worker', () async {
    const silent = 'onmessage = () => {};';
    final workers = <String>[_fake, silent, silent, _broken];
    final engine = WebTextEngine(
      createWorker: () => _worker(workers.removeLast())(),
    );
    addTearDown(engine.dispose);
    // The first one answered, which says nothing about the second.
    await engine.generate(_messages, _options).drain<void>();
    final answer = engine.generate(_messages, _options).toList();
    var answered = false;
    unawaited(answer.then((_) => answered = true));
    final run = engine.runAgent(_messages, const <TextTool>[], _budget);
    final events = run.toList();
    engine.cancelAgent();
    expect((await events).single.finish, 'cancelled');
    expect(answered, isFalse, reason: "the agent's Stop is not the chat's");
    engine.cancel();
    expect((await answer).single.finishReason, TextFinishReason.cancelled);
    final again = engine.generate(_messages, _options).toList();
    engine.cancel();
    expect((await again).single.finishReason, TextFinishReason.cancelled);
    final next = await engine.generate(_messages, _options).toList();
    expect(next.last.finishReason, TextFinishReason.length);
    expect(workers, isEmpty);
  });

  test('a file that did not arrive fails the answer, and the next question gets a new worker', () async {
    var made = 0;
    final engine = WebTextEngine(
      createWorker: () => _worker(made++ == 0 ? _broken : _fake)(),
    );
    addTearDown(engine.dispose);
    final failed = await engine.generate(_messages, _options).toList();
    expect(failed.single.failure, const MissingPagePart('x.mjs'));
    final next = await engine.generate(_messages, _options).toList();
    expect((made, next.last.kind), (2, TextEventKind.done));
  });

  test('a JSON schema comes back as the refusal the page words', () async {
    final engine = WebTextEngine(createWorker: _worker(_fake));
    addTearDown(engine.dispose);
    const schema = TextOptions(
      tools: <TextTool>[],
      toolChoice: TextToolChoice.auto,
      maxNewTokens: 4,
      temperature: 0,
      topP: 1,
      topK: 50,
      jsonSchema: '{"type":"object"}',
      stop: <String>[],
    );
    final events = await engine.generate(_messages, schema).toList();
    expect(events.single.failure!.kind, TextFailureKind.jsonSchemaUnsupported);
  });

  test('an agent run streams the loop\'s events and sends each decision to that run', () async {
    final engine = WebTextEngine(createWorker: _worker(_fake));
    addTearDown(engine.dispose);
    final events = <AgentEventItem>[];
    await engine.runAgent(_messages, const <TextTool>[_act], _budget).forEach((
      e,
    ) {
      events.add(e);
      if (e.kind == AgentEventKind.approvalNeeded) {
        engine
          ..decideAgent('approve', e.callId!)
          ..decideAgent('result', e.callId!, ok: true, content: '{"a":1}');
      }
    });
    expect(events.map((e) => e.kind), <AgentEventKind>[
      AgentEventKind.toolCall,
      AgentEventKind.approvalNeeded,
      AgentEventKind.toolResult,
      AgentEventKind.done,
    ]);
    expect(
      (events.first.name, events[2].ok, events[2].contentJson),
      ('set_observant_settings', true, '{"a":1}'),
    );
    final refused = await engine.runAgent(
      const <TextMessage>[],
      const <TextTool>[_act],
      _budget,
    ).toList();
    expect(refused.last.kind, AgentEventKind.failed);
    expect(refused.last.failureKind, 'invalid_options');
    final remote = await engine
        .runAgent(
          _messages,
          const <TextTool>[_act],
          _budget,
          endpoint: (url: 'http://e:1', model: 'm', apiKey: null),
        )
        .toList();
    expect(
      remote.single.text,
      '{"url":"http://e:1","model":"m"}',
      reason: 'the endpoint goes to the worker, without a key that is not set',
    );
  });

  test('a worker that cannot be made refuses each step, and the next one tries again', () async {
    var asked = 0;
    final working = _worker(_fake);
    final engine = WebTextEngine(
      createWorker: () =>
          asked++ < 3 ? throw StateError('no workers here') : working(),
    );
    addTearDown(engine.dispose);
    final plan = await engine.plan(BrowserTextBackend.cpu);
    expect(plan.errorCode, 'worker-failed');
    expect(plan.errorMessage, contains('no workers here'));
    final answer = await engine.generate(_messages, _options).toList();
    expect(answer.single.failure!.kind, TextFailureKind.modelLoadFailed);
    final run = await engine
        .runAgent(_messages, const <TextTool>[], _budget)
        .toList();
    expect(run.single.failureKind, 'worker-failed');
    expect((await engine.plan(BrowserTextBackend.cpu)).ok, isTrue);
  });

  test('a worker that fails to start fails the running generate instead of hanging', () async {
    final engine = WebTextEngine(
      createWorker: _worker('throw new Error("broken worker");'),
    );
    addTearDown(engine.dispose);
    final events = await engine.generate(_messages, _options).toList();
    expect(events.single.failure!.kind, TextFailureKind.modelLoadFailed);
  });
}
