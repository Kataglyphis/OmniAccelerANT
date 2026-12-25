import 'dart:typed_data';

import 'package:omni_accelerant/src/camera/local_camera_api.dart';
import 'package:omni_accelerant/src/inference/inference_backend.dart';
import 'package:omni_accelerant/src/inference/text_engine.dart';

/// The native side: browser inference does not exist here, and the webcam page detects through the Rust core.
InferenceBackend createInferenceBackend({
  BrowserTextBackend detector = BrowserTextBackend.auto,
}) => const _NativeInferenceBackend();

class _NativeInferenceBackend implements InferenceBackend {
  const _NativeInferenceBackend();

  static const InferenceProbe _refusal = InferenceProbe.refused(
    notWebCode,
    'ORT Web runs in the browser build only',
  );

  @override
  Future<InferenceProbe> plan() async => _refusal;

  @override
  Future<InferenceProbe> load() async => _refusal;

  @override
  Future<InferenceProbe> detect(
    Uint8List image, {
    required double threshold,
  }) async => _refusal;

  @override
  Future<InferenceProbe> classNames() async => _refusal;

  @override
  Future<InferenceProbe> detectFrame(
    CameraFrame frame, {
    required double threshold,
  }) async => _refusal;

  @override
  void dispose() {}
}
