import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:ui_web' as ui_web;

import 'package:web/web.dart' as web;

import 'package:omni_accelerant/src/camera/local_camera_api.dart';

/// The browser's camera: `getUserMedia`, its device list, and frames as transferable `ImageBitmap`s.
LocalCamera createLocalCamera() => _BrowserCamera();

const String _kViewType = 'omni-accelerant-local-camera';
bool _viewRegistered = false;

/// The page's one `<video>`: the view factory hands out the element, so a remount shows the same picture.
final web.HTMLVideoElement _video = web.HTMLVideoElement()
  ..autoplay = true
  ..muted = true
  ..style.width = '100%'
  ..style.height = '100%'
  ..style.objectFit = 'contain'
  ..setAttribute('playsinline', 'true');

class _BrowserCamera implements LocalCamera {
  final HeldStream<web.MediaStream> _held = HeldStream<web.MediaStream>((
    web.MediaStream stream,
  ) {
    for (final web.MediaStreamTrack track in stream.getTracks().toDart) {
      track.stop();
    }
  });

  @override
  CameraRefusal? get unavailable {
    if (!web.window.isSecureContext) return CameraRefusal.insecureContext;
    // Outside a secure context, and in some embedded views, the property is missing, not null.
    final bool hasDevices = (web.window.navigator as JSObject).has(
      'mediaDevices',
    );
    return hasDevices ? null : CameraRefusal.unsupported;
  }

  @override
  String get viewType {
    if (!_viewRegistered) {
      ui_web.platformViewRegistry.registerViewFactory(
        _kViewType,
        (_) => _video,
      );
      _viewRegistered = true;
    }
    return _kViewType;
  }

  @override
  Future<List<CameraDevice>> list() async {
    if (unavailable != null) return const <CameraDevice>[];
    final JSArray<web.MediaDeviceInfo> all = await web
        .window
        .navigator
        .mediaDevices
        .enumerateDevices()
        .toDart;
    final List<CameraDevice> cameras = <CameraDevice>[];
    for (final web.MediaDeviceInfo info in all.toDart) {
      if (info.kind != 'videoinput') continue;
      cameras.add(
        CameraDevice(
          id: info.deviceId,
          label: info.label,
          index: cameras.length,
        ),
      );
    }
    return cameras;
  }

  @override
  Future<CameraSize?> open(String? deviceId) async {
    final CameraRefusal? missing = unavailable;
    if (missing != null) throw CameraRefused(missing);
    // No await before the request is held: a close() right after this call has to overtake it.
    _off();
    final JSAny video = deviceId == null || deviceId.isEmpty
        ? true.toJS
        : <String, Object?>{
            'deviceId': <String, Object?>{'exact': deviceId},
          }.jsify()!;
    final web.MediaStream? stream = await _held.open(
      () => _getUserMedia(
        web.MediaStreamConstraints(video: video, audio: false.toJS),
      ),
    );
    if (stream == null) return null;
    _video.srcObject = stream;
    await _video.play().toDart;
    return CameraSize(_video.videoWidth, _video.videoHeight);
  }

  @override
  Future<CameraFrame?> grab() async {
    if (_held.stream == null || _video.videoWidth == 0) return null;
    return WebCameraFrame(await web.window.createImageBitmap(_video).toDart);
  }

  @override
  Future<void> close() async => _off();

  void _off() {
    // Only the camera that holds the stream clears the page's one `<video>`.
    if (_held.stream != null) _video.srcObject = null;
    _held.close();
  }
}

/// `getUserMedia`, with its rejection read on the JS side: the two compilers wrap a caught JS value differently.
Future<web.MediaStream> _getUserMedia(web.MediaStreamConstraints constraints) {
  final Completer<web.MediaStream> done = Completer<web.MediaStream>();
  web.window.navigator.mediaDevices
      .getUserMedia(constraints)
      .callMethod<JSAny?>(
        'then'.toJS,
        ((web.MediaStream stream) => done.complete(stream)).toJS,
        ((JSAny? error) => done.completeError(
          CameraRefused(
            refusalFor(_jsString(error, 'name')),
            _jsString(error, 'message') ?? '',
          ),
        )).toJS,
      );
  return done.future;
}

String? _jsString(JSAny? value, String key) {
  if (!value.isA<JSObject>()) return null;
  final JSAny? field = (value as JSObject).getProperty<JSAny?>(key.toJS);
  return field.isA<JSString>() ? (field as JSString).toDart : null;
}

/// A browser frame: a transferable `ImageBitmap` of the playing video.
class WebCameraFrame extends CameraFrame {
  WebCameraFrame(this.bitmap) : super(bitmap.width, bitmap.height);

  final web.ImageBitmap bitmap;
}
