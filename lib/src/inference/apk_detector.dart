/// Android's detector lies in the APK, where ORT cannot open it; the plugin copies it out and the core gets its path.
library;

import 'package:flutter/foundation.dart';
import 'package:kataglyphis_native_inference/kataglyphis_native_inference.dart';
import 'package:omni_accelerant/src/rust/api/onnx.dart' show useAppModel;

/// The APK ships no detector, so nothing on Android can detect.
class NoApkDetector implements Exception {
  const NoApkDetector();

  @override
  String toString() => 'this APK ships no detector';
}

void _nameToCore(String path) => useAppModel(path: path);

/// Names the APK's detector to the Rust core and answers its path, or null when the APK ships none; the core takes a repeated path.
Future<String?> nameApkDetector({
  Future<String?> Function() modelPath = NativeInferenceChannel.detectorModel,
  void Function(String path) useModel = _nameToCore,
}) async {
  final String? path = await modelPath();
  if (path != null) useModel(path);
  return path;
}

/// Before a detection outside the live camera page: on Android [nameApkDetector], or [NoApkDetector]; the desktop core finds its own model.
Future<void> requireApkDetector() async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  if (await nameApkDetector() == null) throw const NoApkDetector();
}
