import 'package:flutter/foundation.dart';

/// What a camera keeps of its detector's answer: the score threshold and the class ids. One model for the
/// native webcam and the browser's camera, so the same controls drive both.
class DetectionSettings extends ChangeNotifier {
  DetectionSettings({
    double? scoreThreshold,
    List<int> classes = const <int>[],
    double Function()? defaultThreshold,
  }) : _threshold = scoreThreshold,
       _defaultThreshold = defaultThreshold ?? (() => 0.25),
       _classes = List<int>.unmodifiable(classes);

  double? _threshold;
  final double Function() _defaultThreshold;
  List<int> _classes;

  // Read lazily: the native default comes from the Rust core, asked only once a value is needed.
  double get scoreThreshold => _threshold ??= _defaultThreshold();

  /// Class ids to keep; empty keeps every class, as the core's `classes` does.
  List<int> get classes => _classes;

  /// Whether a box of [classId] at [score] stays: the browser filters its answer by this, the core by the same.
  bool keeps(int classId, double score) =>
      score >= scoreThreshold &&
      (_classes.isEmpty || _classes.contains(classId));

  /// The view's own controls: no restart, the session takes them at its next start; listeners (the saved
  /// settings) still hear of it.
  void remember({double? scoreThreshold, List<int>? classes}) {
    _threshold = scoreThreshold ?? _threshold;
    if (classes != null) _classes = List<int>.unmodifiable(classes);
    notifyListeners();
  }

  /// The agent's acts: a running session takes them at once.
  void setThreshold(double value) {
    _threshold = value;
    changed();
  }

  void setClasses(List<int> ids) {
    _classes = List<int>.unmodifiable(ids);
    changed();
  }

  /// A change from outside the view; `WebcamControl` restarts its session first, [remember] never does.
  @protected
  void changed() => notifyListeners();
}
