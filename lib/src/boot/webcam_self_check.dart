import 'dart:async';

// PlatformInt64Util: i64 is `int` natively and `BigInt` on web — AGENTS.md § 4.
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:kataglyphis_native_inference/kataglyphis_native_inference.dart';
import 'package:omni_accelerant/src/rust/api/webcam.dart';

/// The test pattern's size; any size the plugin accepts would do.
const int webcamCheckWidth = 320;
const int webcamCheckHeight = 240;

/// A test-pattern session into a plugin texture: the first detection event's backend and provider,
/// once a frame reached the texture through `knt_push_frame`; throws otherwise. MIGraphX compiles the model for minutes first.
Future<({String backend, String executionProvider})> runWebcamCheck({
  Duration timeout = const Duration(minutes: 10),
  Duration poll = const Duration(milliseconds: 250),
}) async {
  final int? texture = await NativeInferenceChannel.create(
    webcamCheckWidth,
    webcamCheckHeight,
  );
  if (texture == null) throw StateError('the plugin returned no texture');
  final Completer<DetectionEvent> first = Completer<DetectionEvent>();
  final StreamSubscription<DetectionEvent> session =
      startWebcamInference(
        config: WebcamStreamConfig(
          useTestSource: true,
          width: webcamCheckWidth,
          height: webcamCheckHeight,
          framerate: 30,
          modelPath: '',
          scoreThreshold: defaultScoreThreshold(),
          classes: Int64List(0),
          textureId: PlatformInt64Util.from(texture),
        ),
      ).listen(
        (DetectionEvent event) {
          if (!first.isCompleted) first.complete(event);
        },
        onError: (Object error) {
          if (!first.isCompleted) first.completeError(error);
        },
        onDone: () {
          if (!first.isCompleted) {
            first.completeError(
              StateError('the session ended before its first detection event'),
            );
          }
        },
      );
  try {
    final DetectionEvent event = await first.future.timeout(timeout);
    final DateTime deadline = DateTime.now().add(timeout);
    while (!await NativeInferenceChannel.hasPushedFrame()) {
      if (DateTime.now().isAfter(deadline)) {
        throw StateError(
          'no frame reached the texture through knt_push_frame in ${timeout.inSeconds} s',
        );
      }
      await Future<void>.delayed(poll);
    }
    return (backend: event.backend, executionProvider: event.executionProvider);
  } finally {
    stopWebcamInference();
    await session.cancel();
  }
}

/// `--webcam-check REPORT`: the exit message and code; the report holds the backend and provider, or the error.
Future<(String, int)> webcamCheckCommand(
  String reportPath, {
  required Future<void> Function() init,
  required void Function(String path, Map<String, Object?> report) writeReport,
  Future<({String backend, String executionProvider})> Function() check =
      runWebcamCheck,
}) async {
  try {
    await init();
    final ran = await check();
    writeReport(reportPath, <String, Object?>{
      'backend': ran.backend,
      'execution_provider': ran.executionProvider,
    });
    return (
      'Webcam check: a test-pattern frame reached the texture through '
          'knt_push_frame, ${ran.backend} on ${ran.executionProvider}.',
      0,
    );
  } catch (error) {
    writeReport(reportPath, <String, Object?>{'error': error.toString()});
    return ('Webcam check failed: $error', 1);
  }
}
