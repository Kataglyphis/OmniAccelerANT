import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:omni_accelerant/Pages/DevicePage/esp32_controller.dart';
import 'package:omni_accelerant/Pages/StreamPage/observant_api.dart';
import 'package:omni_accelerant/Pages/StreamPage/observant_api_stub.dart'
    if (dart.library.js_interop) 'package:omni_accelerant/Pages/StreamPage/observant_api_web.dart';
import 'package:omni_accelerant/Pages/StreamPage/webcam_control.dart';
import 'package:omni_accelerant/src/rust/api/agent.dart';
import 'package:omni_accelerant/src/rust/api/onnx.dart';
import 'package:omni_accelerant/src/rust/api/text.dart';
import 'package:omni_accelerant/src/rust/api/webcam.dart' as webcam_api;

/// An act's refusal of its arguments or its state; the model reads the message.
class AgentActError implements Exception {
  const AgentActError(this.message);

  final String message;

  @override
  String toString() => message;
}

/// A tool that changes something: the agent offers it with `acts`, and Dart runs it only once the user approved it.
class AgentAct {
  const AgentAct({
    required this.name,
    required this.description,
    required this.parameters,
    required this.available,
    required this.run,
  });

  final String name;
  final String description;

  /// The JSON Schema of its arguments.
  final Map<String, Object?> parameters;

  /// False where this target cannot run it; the agent is then not offered it.
  final bool available;

  /// Runs the approved call; the answer the model reads.
  final FutureOr<Map<String, Object?>> Function(Map<String, Object?> arguments)
  run;

  TextTool get tool => TextTool(
    name: name,
    description: description,
    parameters: jsonEncode(parameters),
    acts: true,
  );
}

/// What the acts change; the app passes [LiveAgentActHost], tests a fake.
abstract interface class AgentActHost {
  /// Rust webcam inference runs here: Linux and Windows.
  bool get webcamAvailable;

  bool get esp32Available;

  /// The detector's class count, so a class id can be checked.
  int get classCount;

  /// The clear act's definition, as OxidANT's registry gives it.
  TextTool get clearDetectionHistoryTool;

  bool get cameraRunning;

  /// Only the shown Stream page runs a session: [startCamera] needs it.
  bool get streamPageOpen;

  void startCamera();

  void stopCamera();

  void setClasses(List<int> ids);

  void setThreshold(double threshold);

  void clearDetectionHistory();

  void setLed(int red, int green, int blue, int blinkMs);

  /// The web build's ObservANT, which its page talks to; no native build has one yet (TP-W5.6).
  bool get observantAvailable;

  /// POSTs [update] to ObservANT's `/settings`; `null` when nothing answered.
  Future<ObservantReply?> saveObservantSettings(Map<String, Object> update);
}

/// The live app: the shared webcam control, OxidANT's history and the ESP32 bridge.
class LiveAgentActHost implements AgentActHost {
  LiveAgentActHost({
    WebcamControl? webcam,
    Esp32Api? esp32,
    ObservantApi? observant,
  }) : webcam = webcam ?? WebcamControl.instance,
       esp32 = esp32 ?? const RustEsp32Api(),
       observant = observant ?? createObservantApi();

  final WebcamControl webcam;
  final Esp32Api esp32;
  final ObservantApi observant;

  @override
  bool get webcamAvailable => webcam_api.webcamInferenceAvailable();

  @override
  bool get esp32Available => esp32.available;

  @override
  int get classCount => detectorLabels().length;

  @override
  TextTool get clearDetectionHistoryTool => agentClearDetectionHistoryTool();

  @override
  bool get cameraRunning => webcam.running;

  @override
  bool get streamPageOpen => webcam.pageOpen;

  @override
  void startCamera() => webcam.start();

  @override
  void stopCamera() => webcam.stop();

  @override
  void setClasses(List<int> ids) => webcam.setClasses(ids);

  @override
  void setThreshold(double threshold) => webcam.setThreshold(threshold);

  @override
  void clearDetectionHistory() => webcam_api.clearDetectionHistory();

  @override
  void setLed(int red, int green, int blue, int blinkMs) =>
      esp32.setLed(red: red, green: green, blue: blue, blinkMs: blinkMs);

  @override
  bool get observantAvailable => kIsWeb;

  @override
  Future<ObservantReply?> saveObservantSettings(Map<String, Object> update) =>
      observant.postToObservant('/settings', update);
}

const Map<String, Object?> _noArguments = <String, Object?>{
  'type': 'object',
  'properties': <String, Object?>{},
  'additionalProperties': false,
};

Map<String, Object?> _integer(int minimum, int maximum, String description) =>
    <String, Object?>{
      'type': 'integer',
      'minimum': minimum,
      'maximum': maximum,
      'description': description,
    };

int _int(Map<String, Object?> arguments, String name, int min, int max) {
  final value = arguments[name];
  if (value is int && value >= min && value <= max) return value;
  throw AgentActError('$name must be an integer from $min to $max');
}

/// Every act by name, the same names on every target; [AgentAct.available] says which this one runs.
List<AgentAct> agentActs(AgentActHost host) {
  final webcam = host.webcamAvailable;
  final clear = webcam ? host.clearDetectionHistoryTool : null;
  return <AgentAct>[
    AgentAct(
      name: 'start_camera',
      description: 'Starts webcam detection on the open Stream page; detection_history and webcam_status then report it.',
      parameters: _noArguments,
      available: webcam,
      run: (_) {
        if (!host.streamPageOpen) {
          throw const AgentActError(
            'the Stream page must be open to start the camera',
          );
        }
        host.startCamera();
        return <String, Object?>{'started': true};
      },
    ),
    AgentAct(
      name: 'stop_camera',
      description: 'Stops webcam detection.',
      parameters: _noArguments,
      available: webcam,
      run: (_) {
        final was = host.cameraRunning;
        host.stopCamera();
        return <String, Object?>{'stopped': was};
      },
    ),
    AgentAct(
      name: 'set_detection_classes',
      description: 'Sets the classes the webcam reports, by the class ids detection_history uses.',
      parameters: <String, Object?>{
        'type': 'object',
        'properties': <String, Object?>{
          'class_ids': <String, Object?>{
            'type': 'array',
            'items': _integer(0, 999, 'a detector class id'),
            'minItems': 1,
          },
        },
        'required': <String>['class_ids'],
        'additionalProperties': false,
      },
      available: webcam,
      run: (arguments) {
        final ids = arguments['class_ids'];
        final count = host.classCount;
        if (ids is! List || ids.isEmpty) {
          throw const AgentActError('class_ids must be a non-empty list');
        }
        final checked = <int>[
          for (final id in ids)
            if (id is int && id >= 0 && id < count)
              id
            else
              throw AgentActError('$id is no class id from 0 to ${count - 1}'),
        ];
        host.setClasses(checked);
        return <String, Object?>{'class_ids': checked};
      },
    ),
    AgentAct(
      name: 'set_detection_threshold',
      description: 'Sets the score a detection needs, from 0.05 to 0.95; a running camera restarts with it.',
      parameters: <String, Object?>{
        'type': 'object',
        'properties': <String, Object?>{
          'threshold': <String, Object?>{
            'type': 'number',
            'minimum': 0.05,
            'maximum': 0.95,
          },
        },
        'required': <String>['threshold'],
        'additionalProperties': false,
      },
      available: webcam,
      run: (arguments) {
        final value = arguments['threshold'];
        if (value is! num || value < 0.05 || value > 0.95) {
          throw const AgentActError('threshold must be from 0.05 to 0.95');
        }
        host.setThreshold(value.toDouble());
        return <String, Object?>{'threshold': value};
      },
    ),
    AgentAct(
      name: 'clear_detection_history',
      description:
          clear?.description ?? 'Forgets the detection history of this run.',
      parameters: clear == null
          ? _noArguments
          : jsonDecode(clear.parameters) as Map<String, Object?>,
      available: webcam,
      run: (_) {
        host.clearDetectionHistory();
        return <String, Object?>{'cleared': true};
      },
    ),
    AgentAct(
      name: 'set_esp32_led',
      description: 'Sets the connected ESP32 board LED to a colour; blink_ms 0 keeps it on.',
      parameters: <String, Object?>{
        'type': 'object',
        'properties': <String, Object?>{
          'red': _integer(0, 255, 'red'),
          'green': _integer(0, 255, 'green'),
          'blue': _integer(0, 255, 'blue'),
          'blink_ms': _integer(0, 65535, 'blink period; 0 is steady'),
        },
        'required': <String>['red', 'green', 'blue'],
        'additionalProperties': false,
      },
      available: host.esp32Available,
      run: (arguments) {
        final led = (
          _int(arguments, 'red', 0, 255),
          _int(arguments, 'green', 0, 255),
          _int(arguments, 'blue', 0, 255),
          arguments.containsKey('blink_ms')
              ? _int(arguments, 'blink_ms', 0, 65535)
              : 0,
        );
        try {
          host.setLed(led.$1, led.$2, led.$3, led.$4);
        } on Object catch (failure) {
          throw AgentActError('the board did not take it: $failure');
        }
        return <String, Object?>{'set': true};
      },
    ),
    AgentAct(
      name: 'set_observant_settings',
      description: 'Changes the ObservANT camera this page shows: its rotation, the score a detection needs, its name or the COCO classes it counts. Only the fields given change.',
      parameters: <String, Object?>{
        'type': 'object',
        'properties': <String, Object?>{
          'rotate': <String, Object?>{
            'type': 'integer',
            'enum': <int>[0, 90, 180, 270],
          },
          'score': <String, Object?>{
            'type': 'number',
            'minimum': 0.05,
            'maximum': 0.95,
          },
          'name': <String, Object?>{'type': 'string', 'minLength': 1},
          'classes': <String, Object?>{
            'type': 'array',
            'items': <String, Object?>{
              'type': 'string',
              'description': 'a COCO class name',
            },
            'minItems': 1,
          },
        },
        'additionalProperties': false,
      },
      available: host.observantAvailable,
      run: (arguments) async {
        const known = <String>{'rotate', 'score', 'name', 'classes'};
        final unknown = arguments.keys.where((k) => !known.contains(k));
        if (unknown.isNotEmpty) {
          throw AgentActError('no setting ${unknown.join(', ')}');
        }
        final update = <String, Object>{
          for (final MapEntry(:key, :value) in arguments.entries) key: ?value,
        };
        if (update.isEmpty) {
          throw const AgentActError(
            'name at least one of rotate, score, name or classes',
          );
        }
        final reply = await host.saveObservantSettings(update);
        if (reply == null) {
          throw const AgentActError('ObservANT did not answer');
        }
        // ObservANT checks every value and answers a refusal with its reason, which the model reads.
        if (reply.status != 200) {
          throw AgentActError('ObservANT refused it: ${reply.body}');
        }
        try {
          return <String, Object?>{'settings': jsonDecode(reply.body)};
        } on FormatException {
          return <String, Object?>{'settings': reply.body};
        }
      },
    ),
  ];
}
