import 'dart:async';

import 'package:flutter/foundation.dart';
// PlatformInt64Util: i64 is `int` natively and `BigInt` on web — AGENTS.md § 4.
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:omni_accelerant/src/rust/api/webcam.dart';

/// The Stream page's view while it is shown; it runs the session on its texture.
abstract interface class WebcamHost {
  bool get running;

  void start();

  void stop();

  /// Takes the control's threshold and classes; a running session restarts with them.
  void applySettings();
}

/// The Rust webcam's threshold, classes and session, shared by the Stream page and the agent's acts.
class WebcamControl extends ChangeNotifier {
  WebcamControl();

  static final WebcamControl instance = WebcamControl();

  double? _threshold;
  List<int> _classes = const <int>[0];

  /// The test pattern instead of the first camera for a session without the Stream page; CI has no camera.
  bool headlessTestSource = false;

  WebcamHost? _host;
  StreamSubscription<DetectionEvent>? _headless;

  // Read lazily: the core is asked only once a value is needed.
  double get scoreThreshold => _threshold ??= defaultScoreThreshold();

  List<int> get classes => _classes;

  bool get running => _host?.running ?? _headless != null;

  /// The view takes over: a session started without it ends, so one camera has one owner.
  void attach(WebcamHost host) {
    _endHeadless();
    _host = host;
  }

  void detach(WebcamHost host) {
    if (identical(_host, host)) _host = null;
  }

  /// The view's own slider and picker: no restart, the view starts with them.
  void remember({double? scoreThreshold, List<int>? classes}) {
    _threshold = scoreThreshold ?? _threshold;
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

  void start() {
    final host = _host;
    if (host != null) {
      host.start();
    } else {
      _startHeadless();
    }
    notifyListeners();
  }

  void stop() {
    final host = _host;
    if (host != null) {
      host.stop();
    } else {
      _endHeadless();
    }
    notifyListeners();
  }

  void _changed() {
    final host = _host;
    if (host != null) {
      host.applySettings();
    } else if (_headless != null) {
      _startHeadless();
    }
    notifyListeners();
  }

  /// No texture: the frames feed the detection history the agent reads.
  void _startHeadless() {
    _endHeadless();
    late final StreamSubscription<DetectionEvent> run;
    void ended() {
      if (identical(_headless, run)) _headless = null;
    }

    run = startWebcamInference(
      config: WebcamStreamConfig(
        useTestSource: headlessTestSource,
        width: 640,
        height: 480,
        framerate: 30,
        modelPath: '',
        scoreThreshold: scoreThreshold,
        classes: Int64List.fromList(_classes),
        textureId: PlatformInt64Util.from(0),
      ),
    ).listen((_) {}, onError: (Object _) => ended(), onDone: ended);
    _headless = run;
  }

  void _endHeadless() {
    final run = _headless;
    if (run == null) return;
    _headless = null;
    stopWebcamInference();
    unawaited(run.cancel());
  }
}
