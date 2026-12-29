// The agent's live pieces against a mocked Rust core: the shared webcam control, the acts' host and the bridge.
@TestOn('vm')
library;

import 'dart:async';

import 'package:anthology/Widgets/Chat/agent_event.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/agent/agent_acts.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/agent/agent_session.dart';
import 'package:omni_accelerant/Pages/DevicePage/esp32_controller.dart';
import 'package:omni_accelerant/Pages/StreamPage/webcam_control.dart';
import 'package:omni_accelerant/src/rust/api/agent.dart';
import 'package:omni_accelerant/src/rust/api/text.dart';
import 'package:omni_accelerant/src/rust/api/webcam.dart';
import 'package:omni_accelerant/src/rust/frb_generated.dart';

/// The core, recording every call the control, the host and the bridge make.
class _Core extends Fake implements RustLibApi {
  final List<String> log = <String>[];
  final List<WebcamStreamConfig> starts = <WebcamStreamConfig>[];
  StreamController<DetectionEvent>? session;
  StreamController<AgentEventItem>? agent;

  @override
  double crateApiWebcamDefaultScoreThreshold() => 0.25;

  @override
  bool crateApiWebcamWebcamInferenceAvailable() => true;

  @override
  List<String> crateApiOnnxDetectorLabels() => <String>['person', 'cat'];

  @override
  Stream<DetectionEvent> crateApiWebcamStartWebcamInference({
    required WebcamStreamConfig config,
  }) {
    starts.add(config);
    session = StreamController<DetectionEvent>();
    return session!.stream;
  }

  @override
  void crateApiWebcamStopWebcamInference() => log.add('stop');

  @override
  void crateApiWebcamClearDetectionHistory() => log.add('clear');

  @override
  TextTool crateApiAgentAgentClearDetectionHistoryTool() => const TextTool(
    name: 'clear_detection_history',
    description: 'Forgets it.',
    parameters:
        '{"type":"object","properties":{},"additionalProperties":false}',
    acts: true,
  );

  @override
  Stream<AgentEventItem> crateApiAgentAgentRun({
    required TextSource source,
    required List<TextMessage> messages,
    required List<TextTool> tools,
    required AgentRunOptions options,
  }) {
    log.add('run ${tools.length}');
    agent = StreamController<AgentEventItem>();
    return agent!.stream;
  }

  @override
  void crateApiAgentAgentApprove({required String callId}) =>
      log.add('approve $callId');

  @override
  void crateApiAgentAgentDeny({required String callId, String? reason}) =>
      log.add('deny $callId $reason');

  @override
  void crateApiAgentAgentCancel() => log.add('cancel');

  @override
  void crateApiAgentAgentToolResult({
    required String callId,
    required bool ok,
    required String contentJson,
  }) => log.add('result $callId $ok $contentJson');
}

class _Host implements WebcamHost {
  final List<String> did = <String>[];

  @override
  bool running = false;

  @override
  void start() => did.add('start');

  @override
  void stop() => did.add('stop');

  @override
  void applySettings() => did.add('apply');
}

class _Esp32 extends Fake implements Esp32Api {
  final List<String> led = <String>[];
  bool refuse = false;

  @override
  bool get available => true;

  @override
  void setLed({
    required int red,
    required int green,
    required int blue,
    required int blinkMs,
  }) {
    if (refuse) throw StateError('not connected');
    led.add('$red $green $blue $blinkMs');
  }
}

AgentEventItem _call(String id, String name, String arguments) =>
    AgentEventItem(
      kind: AgentEventKind.toolCall,
      callId: id,
      name: name,
      argumentsJson: arguments,
      needsApproval: true,
    );

final AgentRunOptions _options = AgentRunOptions(
  maxSteps: 2,
  maxTokens: 64,
  maxMillis: BigInt.from(1000),
  toolTimeoutMillis: BigInt.from(100),
  generation: const TextOptions(
    maxNewTokens: 8,
    temperature: 0,
    topP: 1,
    topK: 50,
    stop: <String>[],
    tools: <TextTool>[],
    toolChoice: TextToolChoice.auto,
  ),
);

void main() {
  final core = _Core();
  setUpAll(() => RustLib.initMock(api: core));
  setUp(() {
    core.log.clear();
    core.starts.clear();
  });

  test('without the live camera page the control starts nothing and keeps the settings for the page', () {
    final control = WebcamControl();
    expect((control.scoreThreshold, control.running), (0.25, false));
    expect(control.pageOpen, isFalse);
    expect(control.classes, <int>[0]);
    var changes = 0;
    control.addListener(() => changes++);
    expect(
      control.start,
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          'Camera: Live must be open to start the camera',
        ),
      ),
    );
    control
      ..setThreshold(0.5)
      ..setClasses(<int>[1])
      ..stop();
    expect(core.starts, isEmpty, reason: 'no session without a texture');
    expect(core.log, isEmpty);
    expect((control.scoreThreshold, control.classes.single), (0.5, 1));
    expect((control.running, changes), (false, 3));
  });

  test(
    'with the live camera page open the control hands every change to its view',
    () {
      final control = WebcamControl();
      final host = _Host();
      control.attach(host);
      expect(control.pageOpen, isTrue);
      control
        ..remember(scoreThreshold: 0.3, classes: <int>[1])
        ..start()
        ..setThreshold(0.4)
        ..stop();
      expect(host.did, <String>['start', 'apply', 'stop']);
      expect((control.scoreThreshold, control.classes.single), (0.4, 1));
      host.running = true;
      expect(control.running, isTrue);
      control.detach(_Host());
      expect(control.running, isTrue, reason: 'another view leaves this one');
      control.detach(host);
      expect((control.running, control.pageOpen), (false, false));
    },
  );

  test('the live host reaches the control, the core and the board', () {
    final control = WebcamControl();
    final esp32 = _Esp32();
    final host = LiveAgentActHost(webcam: control, esp32: esp32);
    final start = agentActs(host).singleWhere((a) => a.name == 'start_camera');
    expect(
      () => start.run(const <String, Object?>{}),
      throwsA(
        isA<AgentActError>().having(
          (e) => e.toString(),
          'message',
          'Camera: Live must be open to start the camera',
        ),
      ),
    );
    expect(core.starts, isEmpty, reason: 'never a texture-less session');
    final page = _Host();
    control.attach(page);
    expect(host.streamPageOpen, isTrue);
    expect(
      (host.webcamAvailable, host.esp32Available, host.classCount),
      (true, true, 2),
    );
    expect(host.clearDetectionHistoryTool.name, 'clear_detection_history');
    host
      ..setThreshold(0.6)
      ..setClasses(<int>[1])
      ..clearDetectionHistory()
      ..setLed(1, 2, 3, 4)
      ..startCamera();
    page.running = true;
    expect(host.cameraRunning, isTrue);
    host.stopCamera();
    expect((control.scoreThreshold, control.classes.single), (0.6, 1));
    expect(page.did, <String>['apply', 'apply', 'start', 'stop']);
    expect(core.log, <String>['clear']);
    expect(esp32.led, <String>['1 2 3 4']);
    final led = agentActs(host).singleWhere((a) => a.name == 'set_esp32_led');
    esp32.refuse = true;
    expect(
      () => led.run(<String, Object?>{'red': 1, 'green': 2, 'blue': 3}),
      throwsA(isA<AgentActError>()),
    );
    expect(
      () => led.run(<String, Object?>{'red': 256, 'green': 0, 'blue': 0}),
      throwsA(
        isA<AgentActError>().having(
          (e) => e.toString(),
          'message',
          'red must be an integer from 0 to 255',
        ),
      ),
    );
  });

  test('the Rust bridge carries each answer; a broken call, a broken stream and close end cleanly', () async {
    final host = LiveAgentActHost(webcam: WebcamControl(), esp32: _Esp32());
    final session = BridgeAgentSession(
      acts: agentActs(host),
      source: const TextSource(provider: 'cpu'),
      messages: const <TextMessage>[],
      options: _options,
    );
    final seen = <AgentEvent>[];
    session.events.listen(seen.add);
    core.agent!
      ..add(_call('a', 'set_detection_threshold', '[0.4]'))
      ..add(_call('b', 'set_detection_threshold', '{bad'))
      ..add(_call('c', 'rm', '{}'))
      ..add(_call('d', 'stop_camera', ''))
      ..add(_call('x', 'stop_camera', ''));
    await pumpEventQueue();
    for (final id in <String>['a', 'b', 'c', 'd']) {
      await session.approve(id);
    }
    await session.deny('x', reason: 'no');
    core.agent!
      ..add(
        const AgentEventItem(
          kind: AgentEventKind.toolResult,
          callId: 'd',
          needsApproval: false,
          ok: false,
          error: 'no',
        ),
      )
      ..add(
        const AgentEventItem(
          kind: AgentEventKind.failed,
          needsApproval: false,
          failureKind: 'budget',
        ),
      )
      ..add(
        const AgentEventItem(kind: AgentEventKind.piece, needsApproval: false),
      )
      ..addError(StateError('the core broke'));
    await pumpEventQueue();
    await session.stop();
    expect(core.log, <Object>[
      'run 6',
      'approve a',
      'result a false the arguments must be a JSON object',
      'approve b',
      startsWith('result b false the arguments are no JSON'),
      'approve c',
      'result c false rm is no tool on this target',
      'approve d',
      'result d true {"stopped":false}',
      'deny x no',
      'cancel',
    ]);
    expect(seen.whereType<AgentToolResult>().single.error, 'no');
    expect(seen.whereType<AgentFailed>().map((f) => f.failureKind), <String>[
      'budget',
      'bridge',
      'bridge',
    ]);
    await session.close();
    await session.finished;
    expect(core.log.last, 'cancel');
  });
}
