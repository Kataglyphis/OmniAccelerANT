@TestOn('browser')
library;

import 'dart:js_interop';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:omni_accelerant/src/profiling/profiling_clock_web.dart';
import 'package:web/web.dart' as web;

import 'package:omni_accelerant/src/camera/local_camera_api.dart';
import 'package:omni_accelerant/src/camera/local_camera_web.dart';
import 'package:omni_accelerant/src/inference/inference_backend_web.dart';
import 'package:omni_accelerant/src/inference/text_engine.dart';

/// A frame from another platform's camera, which the browser backend cannot read.
class _OtherFrame extends CameraFrame {
  const _OtherFrame() : super(1, 1);
}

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

/// Answers each step with a provenance whose reason names the step, after [before] lines the binding must ignore.
String _answering({String before = ''}) =>
    '''
onmessage = (event) => {
  const m = JSON.parse(event.data);
  $before
  postMessage(JSON.stringify({ id: m.id, ok: true, provenance: { build: 'cpu', provider: 'wasm',
    reason: m.op === 'plan' ? 'no-webgpu' : 'no-adapter', capabilities: { webgpu: m.op !== 'plan' } } }));
};
''';

void main() {
  test(
    'plan and load reach the worker and their provenance comes back',
    () async {
      final backend = WebInferenceBackend(createWorker: _worker(_answering()));
      addTearDown(backend.dispose);
      final plan = await backend.plan();
      expect(
        [plan.ok, plan.provenance!.build, plan.provenance!.reasonCode],
        [true, 'cpu', 'no-webgpu'],
      );
      final load = await backend.load();
      expect(load.provenance!.reasonCode, 'no-adapter');
      expect(load.provenance!.capabilities.webgpu, isTrue);
    },
  );

  test('the detector choice goes with every step (TP-W4.4)', () async {
    final backend = WebInferenceBackend(
      detector: BrowserTextBackend.cpu,
      createWorker: _worker('''
onmessage = (event) => {
  const m = JSON.parse(event.data);
  postMessage(JSON.stringify({ id: m.id, ok: true, provenance: { build: m.backend, provider: 'wasm', reason: m.op } }));
};
'''),
    );
    addTearDown(backend.dispose);
    expect((await backend.plan()).provenance!.build, 'cpu');
    expect((await backend.load()).provenance!.build, 'cpu');
    final auto = WebInferenceBackend(createWorker: _worker(_answering()));
    addTearDown(auto.dispose);
    expect(auto.detector, BrowserTextBackend.auto);
  });

  test(
    'a refusal comes back with its code and the choice made before it',
    () async {
      final backend = WebInferenceBackend(
        createWorker: _worker('''
onmessage = (event) => {
  const m = JSON.parse(event.data);
  postMessage(JSON.stringify({ id: m.id, ok: false, error: { code: 'unverifiable', message: 'no crypto.subtle' },
    provenance: { build: 'cpu', provider: 'wasm', reason: 'no-secure-context' } }));
};
'''),
      );
      addTearDown(backend.dispose);
      final probe = await backend.load();
      expect(
        [probe.ok, probe.errorCode, probe.errorMessage],
        [false, 'unverifiable', 'no crypto.subtle'],
      );
      expect(probe.provenance!.reasonCode, 'no-secure-context');
    },
  );

  test(
    'classNames asks the worker by its op and reads its names (TP-W5.2)',
    () async {
      final backend = WebInferenceBackend(
        createWorker: _worker('''
onmessage = (event) => {
  const m = JSON.parse(event.data);
  postMessage(JSON.stringify(m.op === 'classNames'
    ? { id: m.id, ok: true, classes: ['person', 'bicycle', 7] }
    : { id: m.id, ok: false, error: { code: 'unexpected', message: m.op } }));
};
'''),
      );
      addTearDown(backend.dispose);
      final probe = await backend.classNames();
      expect(probe.ok, isTrue);
      expect(probe.classNames, <String>['person', 'bicycle']);
    },
  );

  test('foreign messages, wrong ids and non-JSON are ignored', () async {
    final backend = WebInferenceBackend(
      createWorker: _worker(
        _answering(
          before: "postMessage('not json'); postMessage(JSON.stringify({ id: 999, ok: false })); postMessage(42);",
        ),
      ),
    );
    addTearDown(backend.dispose);
    expect((await backend.plan()).ok, isTrue);
  });

  test('two steps in flight each get their own answer', () async {
    final backend = WebInferenceBackend(
      createWorker: _worker('''
const held = [];
onmessage = (event) => {
  held.push(JSON.parse(event.data));
  if (held.length < 2) return;
  for (const m of held.reverse()) postMessage(JSON.stringify({ id: m.id, ok: true, provenance: { build: m.op } }));
};
'''),
    );
    addTearDown(backend.dispose);
    final answers = await Future.wait([backend.plan(), backend.load()]);
    expect(answers.map((a) => a.provenance!.build), ['plan', 'load']);
  });

  test('a worker that never answers times out', () async {
    final backend = WebInferenceBackend(
      createWorker: _worker('onmessage = () => {};'),
      timeout: const Duration(milliseconds: 300),
    );
    addTearDown(backend.dispose);
    final probe = await backend.plan();
    expect(probe.errorCode, 'timeout');
  });

  test(
    'a worker whose script fails refuses, and the next step starts a new one',
    () async {
      var started = 0;
      final broken = _worker('this is not JavaScript');
      final working = _worker(_answering());
      final backend = WebInferenceBackend(
        createWorker: () => started++ == 0 ? broken() : working(),
        timeout: const Duration(seconds: 20),
      );
      addTearDown(backend.dispose);
      expect((await backend.plan()).errorCode, 'worker-failed');
      expect((await backend.plan()).ok, isTrue);
      expect(started, 2);
    },
  );

  test('detect sends the image bytes beside the request and leaves the caller\'s bytes whole', () async {
    final backend = WebInferenceBackend(
      createWorker: _worker('''
onmessage = (event) => {
  const carried = typeof event.data === 'string' ? { request: event.data } : event.data;
  const m = JSON.parse(carried.request);
  const bytes = new Uint8Array(carried.image || new ArrayBuffer(0));
  postMessage(JSON.stringify({ id: m.id, ok: true, provenance: { build: 'cpu' }, width: bytes.length,
    height: Math.round(m.threshold * 100), ms: { run: 1 },
    detections: [{ box: [0, 0, 1, 1], score: bytes[0] / 100, class: 15, label: m.op }] }));
};
'''),
    );
    addTearDown(backend.dispose);
    final image = Uint8List.fromList([42, 1, 2]);
    final probe = await backend.detect(image, threshold: 0.3);
    final d = probe.detection!;
    expect(
      [d.width, d.height, d.detections.single.label, d.detections.single.score],
      [3, 30, 'detect', 0.42],
    );
    expect(image, [42, 1, 2], reason: 'the page still shows the image it sent');
  });

  test('detectFrame transfers the camera frame to the worker, and a foreign frame is refused', () async {
    final backend = WebInferenceBackend(
      createWorker: _worker('''
onmessage = (event) => {
  const m = JSON.parse(event.data.request);
  const f = event.data.frame;
  postMessage(JSON.stringify({ id: m.id, ok: true, provenance: { build: 'cpu' }, width: f.width, height: f.height,
    ms: { run: 1 }, ended: performance.timeOrigin + performance.now() - m.origin, detections: [{ box: [0, 0, 1, 1], score: 0.5, class: 0, label: m.op + ':' + (f instanceof ImageBitmap) }] }));
};
'''),
    );
    addTearDown(backend.dispose);
    final canvas = web.OffscreenCanvas(64, 48)..getContext('2d');
    final bitmap = canvas.transferToImageBitmap();
    final int askedUs = profilingNow();
    final probe = await backend.detectFrame(
      WebCameraFrame(bitmap),
      threshold: 0.3,
    );
    final d = probe.detection!;
    expect(
      [d.width, d.height, d.detections.single.label],
      [64, 48, 'detectFrame:true'],
    );
    expect(
      d.endedMs! * 1000,
      allOf(greaterThan(askedUs - 1000), lessThan(profilingNow() + 1000)),
      reason: 'the worker\'s end is on the clock the Profiling page records by',
    );
    expect(
      bitmap.width,
      0,
      reason: 'transferred, not copied: the page no longer holds the frame',
    );
    final foreign = await backend.detectFrame(
      const _OtherFrame(),
      threshold: 0.3,
    );
    expect(foreign.errorCode, 'no-frame');
  });

  test('dispose ends what still waits', () async {
    final backend = WebInferenceBackend(
      createWorker: _worker('onmessage = () => {};'),
    );
    final waiting = backend.plan();
    backend.dispose();
    expect((await waiting).errorCode, 'disposed');
  });
}
