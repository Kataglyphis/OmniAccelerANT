import 'package:flutter/foundation.dart';
import 'package:omni_accelerant/src/camera_view/detection_settings.dart';
import 'package:omni_accelerant/src/inference/execution_providers.dart';
import 'package:omni_accelerant/src/rust/api/webcam.dart';

/// The Stream page's view while it is shown; it runs the session on its texture.
abstract interface class WebcamHost {
  bool get running;

  void start();

  void stop();

  /// Takes the control's threshold and classes; a running session restarts with them.
  void applySettings();
}

/// The Rust webcam's threshold, classes, device, model and session, shared by the Stream page and the agent's acts.
class WebcamControl extends DetectionSettings {
  WebcamControl()
    : super(classes: const <int>[0], defaultThreshold: defaultScoreThreshold);

  static final WebcamControl instance = WebcamControl();

  /// The device for the camera and for pictures: an `inferenceDevices` name or [autoDevice], kept between runs.
  /// A named one that cannot load fails with its reason.
  final ValueNotifier<String> chosenDevice = ValueNotifier<String>(autoDevice);

  String get device => chosenDevice.value;

  /// The ONNX file to detect with, for the next start; empty for the app's own.
  String modelPath = '';

  WebcamHost? _host;

  /// True while the Stream page is shown; only it runs a session.
  bool get pageOpen => _host != null;

  bool get running => _host?.running ?? false;

  void attach(WebcamHost host) => _host = host;

  void detach(WebcamHost host) {
    if (identical(_host, host)) _host = null;
  }

  /// The view's own slider, filter and device picker: no restart, the view starts with them.
  @override
  void remember({double? scoreThreshold, List<int>? classes, String? device}) {
    if (device != null) chosenDevice.value = device;
    super.remember(scoreThreshold: scoreThreshold, classes: classes);
  }

  /// Starts the Stream page's session; without the page there is no texture to show it on.
  void start() {
    final host = _host;
    if (host == null) {
      throw StateError('the Stream page must be open to start the camera');
    }
    host.start();
    notifyListeners();
  }

  void stop() {
    _host?.stop();
    notifyListeners();
  }

  @override
  void changed() {
    _host?.applySettings();
    super.changed();
  }
}
