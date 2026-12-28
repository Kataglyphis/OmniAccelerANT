import 'package:flutter/foundation.dart';
import 'package:omni_accelerant/src/camera_view/detection_settings.dart';
import 'package:omni_accelerant/src/inference/execution_providers.dart';

/// Why the camera does not start; the agent's model reads it and names the page to the user, as the palette does.
const String liveCameraClosed = 'Camera: Live must be open to start the camera';

/// The live camera page's view while it is mounted; it runs the session on its texture.
abstract interface class WebcamHost {
  bool get running;

  void start();

  void stop();

  /// Takes the control's threshold and classes; a running session restarts with them.
  void applySettings();
}

/// The Rust webcam's threshold, classes, device, model and session, shared by the live camera page and the agent's acts.
class WebcamControl extends DetectionSettings {
  WebcamControl() : super(classes: const <int>[0]);

  static final WebcamControl instance = WebcamControl();

  /// The device for the camera and for pictures: an `inferenceDevices` name or [autoDevice], kept between runs.
  /// A named one that cannot load fails with its reason.
  final ValueNotifier<String> chosenDevice = ValueNotifier<String>(autoDevice);

  String get device => chosenDevice.value;

  /// The ONNX file to detect with, for the next start; empty for the app's own.
  String modelPath = '';

  WebcamHost? _host;

  /// True once the live camera page was opened; only it runs a session.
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

  /// Starts the live camera page's session; without the page there is no texture to show it on.
  void start() {
    final host = _host;
    if (host == null) {
      throw StateError(liveCameraClosed);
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
