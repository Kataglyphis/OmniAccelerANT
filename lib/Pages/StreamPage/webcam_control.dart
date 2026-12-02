import 'package:flutter/foundation.dart';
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

/// The Rust webcam's threshold, classes, device and session, shared by the Stream page and the agent's acts.
class WebcamControl extends ChangeNotifier {
  WebcamControl();

  static final WebcamControl instance = WebcamControl();

  double? _threshold;
  List<int> _classes = const <int>[0];

  /// An `inferenceDevices` name or [autoDevice]; a named one that cannot load fails the start.
  String device = autoDevice;

  WebcamHost? _host;

  // Read lazily: the core is asked only once a value is needed.
  double get scoreThreshold => _threshold ??= defaultScoreThreshold();

  List<int> get classes => _classes;

  /// True while the Stream page is shown; only it runs a session.
  bool get pageOpen => _host != null;

  bool get running => _host?.running ?? false;

  void attach(WebcamHost host) => _host = host;

  void detach(WebcamHost host) {
    if (identical(_host, host)) _host = null;
  }

  /// The view's own slider and picker: no restart, the view starts with them.
  void remember({double? scoreThreshold, List<int>? classes, String? device}) {
    _threshold = scoreThreshold ?? _threshold;
    this.device = device ?? this.device;
    if (classes != null) _classes = List<int>.unmodifiable(classes);
  }

  void setThreshold(double value) {
    _threshold = value;
    _changed();
  }

  void setClasses(List<int> ids) {
    _classes = List<int>.unmodifiable(ids);
    _changed();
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

  void _changed() {
    _host?.applySettings();
    notifyListeners();
  }
}
