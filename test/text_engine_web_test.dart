@TestOn('browser')
library;

import 'dart:js_interop';

import 'package:flutter_test/flutter_test.dart';
import 'package:web/web.dart' as web;

import 'package:omni_accelerant/src/inference/text_engine.dart';
import 'package:omni_accelerant/src/inference/text_engine_web.dart';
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

/// The inference worker's text protocol in miniature: progress before the load's answer, three pieces, and cancel.
const String _fake = '''
let cancelled = false;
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
  if (m.op === 'cancel') { cancelled = true; send({ id: m.id, ok: true, cancelled: true }); }
  if (m.op === 'generate') {
    if (m.options.json_schema) { send({ id: m.id, ok: false, done: true, error: { code: 'json_schema_unsupported', message: 'no grammar' } }); return; }
    for (const piece of ['de', 'f', 'g']) {
      await new Promise((r) => setTimeout(r, 30));
      if (cancelled) break;
      send({ id: m.id, done: false, token: 1, text: piece + '|' + m.messages[0].content + '|' + m.options.max_new_tokens });
    }
    send({ id: m.id, ok: true, done: true, stop_reason: cancelled ? 'cancelled' : 'length', completion_tokens: 3 });
  }
};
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
const _messages = <TextMessage>[
  TextMessage(toolCalls: <TextToolCall>[], role: 'user', content: 'abc'),
];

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

  test('cancel names the running generate, which ends cancelled', () async {
    final engine = WebTextEngine(createWorker: _worker(_fake));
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

  test('a worker that fails to start fails the running generate instead of hanging', () async {
    final engine = WebTextEngine(
      createWorker: _worker('throw new Error("broken worker");'),
    );
    addTearDown(engine.dispose);
    final events = await engine.generate(_messages, _options).toList();
    expect(events.single.failure!.kind, TextFailureKind.modelLoadFailed);
  });
}
