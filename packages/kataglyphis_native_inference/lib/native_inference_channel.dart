import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// The channel all three platform plugins answer on.
const String kNativeInferenceChannelName = 'kataglyphis_native_inference';

/// A platform whose plugin answers on [kNativeInferenceChannelName].
enum PluginPlatform { android, linux, windows }

/// One method of the channel: what it takes, what it answers, and which error codes each platform sends.
class PluginMethod {
  const PluginMethod(
    this.name, {
    required this.arguments,
    required this.result,
    required this.errors,
  });

  final String name;
  final String arguments;
  final String result;

  /// Error codes per platform; a platform missing here answers "not implemented".
  final Map<PluginPlatform, List<String>> errors;

  Iterable<PluginPlatform> get platforms => errors.keys;
}

/// The channel's whole API; `test/plugin_channel_test.dart` holds it against the Kotlin, Linux and Windows handlers.
const List<PluginMethod> kNativeInferenceMethods = <PluginMethod>[
  ..._androidDetectionMethods,
  PluginMethod(
    'getPlatformVersion',
    arguments: 'none',
    result: 'String',
    errors: {
      PluginPlatform.android: [],
      PluginPlatform.linux: [],
      PluginPlatform.windows: [],
    },
  ),
  PluginMethod(
    'create',
    arguments: '[width, height]',
    result: 'int texture id; a second create answers the first id',
    errors: {
      PluginPlatform.android: ['no_controller', 'bad_args', 'create_failed'],
      PluginPlatform.linux: ['bad_args', 'create_failed'],
      PluginPlatform.windows: ['bad_args', 'create_failed'],
    },
  ),
  PluginMethod(
    'hasPushedFrame',
    arguments: 'none',
    result: 'bool',
    errors: {PluginPlatform.linux: [], PluginPlatform.windows: []},
  ),
  PluginMethod(
    'setPipeline',
    arguments: 'String launch line',
    result: 'null',
    errors: {
      PluginPlatform.android: ['bad_args', 'no_controller', 'command_failed'],
    },
  ),
  PluginMethod(
    'play',
    arguments: 'none',
    result: 'null',
    errors: {
      PluginPlatform.android: ['no_controller', 'command_failed'],
    },
  ),
  PluginMethod(
    'pause',
    arguments: 'none',
    result: 'null',
    errors: {
      PluginPlatform.android: ['no_controller', 'command_failed'],
    },
  ),
  PluginMethod(
    'stop',
    arguments: 'none',
    result: 'null',
    errors: {
      PluginPlatform.android: ['no_controller', 'command_failed'],
    },
  ),
  PluginMethod(
    'pipelineFailure',
    arguments: 'int milliseconds without a frame that count as one',
    result: 'String why no more pictures come, or null while they do',
    errors: {
      PluginPlatform.android: ['bad_args', 'no_controller', 'command_failed'],
    },
  ),
  PluginMethod(
    'diagnose',
    arguments: 'none',
    result: 'String',
    errors: {
      PluginPlatform.android: ['no_controller', 'command_failed'],
    },
  ),
  PluginMethod(
    'setColor',
    arguments: '[r, g, b]',
    result: 'null',
    errors: {
      PluginPlatform.android: ['bad_args', 'no_controller', 'command_failed'],
      PluginPlatform.windows: ['no_texture', 'bad_args'],
    },
  ),
];

/// TP-W5.3's two Android methods: the detector's frame and the model the APK ships.
const List<PluginMethod> _androidDetectionMethods = <PluginMethod>[
  PluginMethod(
    'latestFrame',
    arguments: 'none',
    result:
        '{width, height, rgba} of `appsink name=frames`, or null without one',
    errors: {
      PluginPlatform.android: ['no_controller', 'command_failed'],
    },
  ),
  PluginMethod(
    'detectorModel',
    arguments: 'none',
    result:
        'String path of the APK\'s detector, copied out of its assets, or null without one',
    errors: {
      PluginPlatform.android: ['no_controller', 'command_failed'],
    },
  ),
];

/// The platform this build's plugin runs on, or null on web and where no plugin is registered.
PluginPlatform? currentPluginPlatform() {
  if (kIsWeb) return null;
  return switch (defaultTargetPlatform) {
    TargetPlatform.android => PluginPlatform.android,
    TargetPlatform.linux => PluginPlatform.linux,
    TargetPlatform.windows => PluginPlatform.windows,
    _ => null,
  };
}

/// Whether [platform]'s plugin answers [method].
bool pluginAnswers(String method, PluginPlatform? platform) =>
    kNativeInferenceMethods.any(
      (m) => m.name == method && m.errors.containsKey(platform),
    );

/// Typed calls on the channel; app code calls these instead of naming methods.
abstract final class NativeInferenceChannel {
  static const MethodChannel channel = MethodChannel(
    kNativeInferenceChannelName,
  );

  static Future<String?> getPlatformVersion() =>
      channel.invokeMethod<String>('getPlatformVersion');

  static Future<int?> create(int width, int height) =>
      channel.invokeMethod<int>('create', <int>[width, height]);

  static Future<bool> hasPushedFrame() async =>
      await channel.invokeMethod<bool>('hasPushedFrame') ?? false;

  static Future<void> setPipeline(String launchLine) =>
      channel.invokeMethod<void>('setPipeline', launchLine);

  static Future<void> play() => channel.invokeMethod<void>('play');

  static Future<void> pause() => channel.invokeMethod<void>('pause');

  static Future<void> stop() => channel.invokeMethod<void>('stop');

  static Future<String?> diagnose() => channel.invokeMethod<String>('diagnose');

  /// Why the playing pipeline gives no more pictures, such as [silence] without one; null while they come (Android).
  static Future<String?> pipelineFailure(Duration silence) => channel
      .invokeMethod<String>('pipelineFailure', silence.inMilliseconds);

  static Future<void> setColor(int r, int g, int b) =>
      channel.invokeMethod<void>('setColor', <int>[r, g, b]);

  /// The newest RGBA frame the pipeline's `appsink name=frames` holds, or null without one (Android).
  static Future<PluginFrame?> latestFrame() async {
    final Map<Object?, Object?>? frame = await channel
        .invokeMapMethod<Object?, Object?>('latestFrame');
    if (frame == null) return null;
    return PluginFrame(
      width: frame['width']! as int,
      height: frame['height']! as int,
      rgba: frame['rgba']! as Uint8List,
    );
  }

  /// The path of the detector the APK ships, copied out of its assets once; null when it ships none (Android).
  static Future<String?> detectorModel() =>
      channel.invokeMethod<String>('detectorModel');
}

/// One packed RGBA frame from the plugin.
@immutable
class PluginFrame {
  const PluginFrame({
    required this.width,
    required this.height,
    required this.rgba,
  });

  final int width;
  final int height;
  final Uint8List rgba;
}
