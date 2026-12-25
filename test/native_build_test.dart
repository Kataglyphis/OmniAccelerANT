import 'dart:typed_data';

import 'package:flutter/widgets.dart' show Widget;
import 'package:flutter_test/flutter_test.dart';

import 'package:omni_accelerant/Pages/AiPlaygroundPage/browser_text_model.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/playground_settings.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/text_client.dart';
import 'package:omni_accelerant/Pages/StreamPage/observant_api_stub.dart'
    as observant;
import 'package:omni_accelerant/settings/webrtc_settings.dart';
import 'package:omni_accelerant/src/camera/local_camera_api.dart';
import 'package:omni_accelerant/src/camera/local_camera_stub.dart' as camera;
import 'package:omni_accelerant/src/inference/inference_backend.dart';
import 'package:omni_accelerant/src/inference/inference_backend_stub.dart'
    as inference;
import 'package:omni_accelerant/src/inference/text_engine.dart';
import 'package:omni_accelerant/src/inference/text_engine_stub.dart' as text;
import 'package:omni_accelerant/src/rust/api/text.dart';
import 'package:omni_accelerant/src/rust/api/agent.dart';

class _Frame extends CameraFrame {
  _Frame() : super(2, 2);
}

const TextOptions _options = TextOptions(
  tools: <TextTool>[],
  toolChoice: TextToolChoice.auto,
  maxNewTokens: 8,
  temperature: 0,
  topP: 1,
  topK: 1,
  stop: <String>[],
);

const List<TextMessage> _hello = <TextMessage>[
  TextMessage(toolCalls: <TextToolCall>[], role: 'user', content: 'hi'),
];

void main() {
  test(
    'the native text engine refuses every step with the not-web code',
    () async {
      final TextEngine engine = text.createTextEngine();
      for (final TextEngineReply reply in <TextEngineReply>[
        await engine.plan(BrowserTextBackend.auto),
        await engine.load(BrowserTextBackend.cpu, (_, _) {}),
      ]) {
        expect(reply.ok, isFalse);
        expect(reply.errorCode, notWebCode);
      }
      final List<TextEvent> events = await engine
          .generate(_hello, _options)
          .toList();
      expect(events.single.kind, TextEventKind.failed);
      expect(events.single.failure?.message, contains('browser build only'));
      final List<AgentEventItem> agent = await engine
          .runAgent(
            _hello,
            const <TextTool>[],
            AgentRunOptions(
              maxSteps: 1,
              maxTokens: 8,
              maxMillis: BigInt.one,
              toolTimeoutMillis: BigInt.one,
              generation: _options,
            ),
          )
          .toList();
      expect(agent.single.kind, AgentEventKind.failed);
      engine
        ..decideAgent('deny', 'call-1')
        ..cancel()
        ..dispose();
    },
  );

  test(
    'the native inference backend refuses plan, load and both detects',
    () async {
      final InferenceBackend backend = inference.createInferenceBackend();
      for (final InferenceProbe probe in <InferenceProbe>[
        await backend.plan(),
        await backend.load(),
        await backend.detect(Uint8List(4), threshold: 0.25),
        await backend.detectFrame(_Frame(), threshold: 0.25),
      ]) {
        expect(probe.ok, isFalse);
        expect(probe.errorCode, notWebCode);
      }
      backend.dispose();
    },
  );

  test(
    'the native build has no ObservANT origin: every call answers nothing',
    () async {
      final api = observant.createObservantApi();
      expect(await api.fetchHealthz(), isNull);
      expect(await api.fetchFrom('/healthz'), isNull);
      expect(await api.fetchVisits(), isNull);
      expect(await api.fetchObservantSettings(), isNull);
      expect(
        await api.saveObservantSettings(<String, Object>{'a': 1}),
        isFalse,
      );
      expect(
        await api.postToObservant('/ask', <String, Object>{'q': 'x'}),
        isNull,
      );
      expect(
        await api.streamFromObservant('/ask', <String, Object>{'q': 'x'}),
        isNull,
      );
      expect(observant.observantUrl('/arrival.jpg'), '/arrival.jpg');
      expect(observant.remoteObservantPanel(), isNull);
      expect(observant.remoteObservantTile(const <Widget>[]), isNull);
    },
  );

  test('the native camera has no platform view to embed', () {
    expect(camera.createLocalCamera().viewType, isEmpty);
  });

  test(
    'camera devices compare by id, label and index; a refusal names its reason',
    () {
      // Built at run time, so the constructors themselves run.
      final String id = 'cam';
      final CameraDevice a = CameraDevice(id: id, label: 'USB', index: 0);
      expect(a, CameraDevice(id: id, label: 'USB', index: 0));
      expect(a.hashCode, CameraDevice(id: id, label: 'USB', index: 0).hashCode);
      expect(a, isNot(CameraDevice(id: id, label: 'USB', index: 1)));
      expect(a, isNot(CameraDevice(id: id, label: '', index: 0)));
      expect(a == Object(), isFalse);
      final CameraSize size = CameraSize(a.index + 640, 480);
      expect(size.width, 640);
      expect(
        CameraRefused(CameraRefusal.denied, id).toString(),
        'CameraRefused(denied: cam)',
      );
    },
  );

  test('a local source with a browser model asks that model, which wants loading first', () async {
    final client = DefaultTextClient(
      browser: BrowserTextModel(createEngine: text.createTextEngine),
    );
    final List<TextEvent> events = await client
        .generate(
          const PlaygroundSettings(kind: PlaygroundSourceKind.local),
          _hello,
        )
        .toList();
    expect(events.single.kind, TextEventKind.failed);
    expect(events.single.failure?.message, 'load the model first');
  });

  test('a string list that is not a list is refused by name', () {
    expect(
      () => WebRTCSettings.fromJsonFile(<String, dynamic>{
        'signalingServerUrl': 'ws://127.0.0.1:8443',
        'reconnectionTimeoutMs': 1000,
        'stunServers': 'stun:x',
      }),
      throwsA(
        isA<FormatException>().having(
          (FormatException e) => e.message,
          'message',
          contains('"stunServers" must be a List'),
        ),
      ),
    );
  });
}
