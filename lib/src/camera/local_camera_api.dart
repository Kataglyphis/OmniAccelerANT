/// The visitor's own camera on the web build: what the browser lists, why it refused, and the measured rate.
library;

/// Why the browser gave no camera; each one has its own text on the page.
enum CameraRefusal {
  /// The page is not a secure context, so `navigator.mediaDevices` does not exist.
  insecureContext,

  /// This build has no browser camera, as on the native platforms.
  unsupported,

  /// The visitor or a permissions policy said no.
  denied,

  /// No camera is attached, or the chosen one is gone.
  noCamera,

  /// Another program holds the camera.
  inUse,

  /// The camera cannot give what was asked.
  overconstrained,

  /// Anything else; the message says what.
  other,
}

/// The refusal a `getUserMedia` DOMException name stands for, older Chrome spellings included.
CameraRefusal refusalFor(String? name) => switch (name) {
  'NotAllowedError' ||
  'PermissionDeniedError' ||
  'SecurityError' => CameraRefusal.denied,
  'NotFoundError' || 'DevicesNotFoundError' => CameraRefusal.noCamera,
  'NotReadableError' ||
  'TrackStartError' ||
  'AbortError' => CameraRefusal.inUse,
  'OverconstrainedError' ||
  'ConstraintNotSatisfiedError' => CameraRefusal.overconstrained,
  _ => CameraRefusal.other,
};

/// A refused open, with the browser's own words.
class CameraRefused implements Exception {
  final CameraRefusal reason;
  final String message;

  const CameraRefused(this.reason, [this.message = '']);

  @override
  String toString() => 'CameraRefused(${reason.name}: $message)';
}

/// One video input the browser lists.
class CameraDevice {
  final String id;

  /// Empty until the visitor granted the camera once; [name] then counts instead.
  final String label;
  final int index;

  const CameraDevice({
    required this.id,
    required this.label,
    required this.index,
  });

  String get name => label.isNotEmpty ? label : 'Camera ${index + 1}';

  @override
  bool operator ==(Object other) =>
      other is CameraDevice &&
      other.id == id &&
      other.label == label &&
      other.index == index;

  @override
  int get hashCode => Object.hash(id, label, index);
}

/// The frame size the open camera delivers.
class CameraSize {
  final int width;
  final int height;

  const CameraSize(this.width, this.height);
}

/// The browser camera the webcam page drives; one implementation per platform.
abstract interface class LocalCamera {
  /// The reason the camera cannot open before anyone asks, or `null` when it may.
  CameraRefusal? get unavailable;

  /// The platform view type of the camera's `<video>`, registered on the first open.
  String get viewType;

  /// The video inputs, in the browser's order.
  Future<List<CameraDevice>> list();

  /// Starts [deviceId], or the browser's default for `null`; throws [CameraRefused].
  /// `null` when a later [open] or [close] overtook it: the camera it brought is already off.
  Future<CameraSize?> open(String? deviceId);

  /// The current frame, or `null` before the first frame; whoever detects in it takes it over.
  Future<CameraFrame?> grab();

  /// Stops every track, so the camera light goes out, a pending [open]'s included.
  Future<void> close();
}

/// The one stream a camera holds. A browser answers a request late, after a permission prompt, so a
/// later [open] or [close] has to stop the stream an earlier request still brings.
class HeldStream<S> {
  HeldStream(this.stop);

  final void Function(S stream) stop;
  S? _stream;
  int _turn = 0;

  S? get stream => _stream;

  /// Stops what is held, then holds what [request] brings; `null` when it was overtaken.
  Future<S?> open(Future<S> Function() request) async {
    close();
    final int turn = _turn;
    final S stream = await request();
    if (turn != _turn) {
      stop(stream);
      return null;
    }
    return _stream = stream;
  }

  void close() {
    _turn++;
    final S? held = _stream;
    _stream = null;
    if (held != null) stop(held);
  }
}

/// Frames per second over the last [window] frames.
class FrameRate {
  final int window;
  final List<Duration> _times = <Duration>[];

  FrameRate({this.window = 30}) : assert(window >= 2);

  /// Records a frame shown at [at], a monotonic time.
  void add(Duration at) {
    _times.add(at);
    if (_times.length > window) _times.removeAt(0);
  }

  /// 0 until two frames came; the rate over the frames in the window otherwise.
  double get fps {
    if (_times.length < 2) return 0;
    final int micros = (_times.last - _times.first).inMicroseconds;
    return micros <= 0 ? 0 : (_times.length - 1) * 1e6 / micros;
  }

  void reset() => _times.clear();
}

/// One grabbed frame; each platform's camera hands out its own subclass with the pixels.
abstract class CameraFrame {
  const CameraFrame(this.width, this.height);

  final int width;
  final int height;
}
