import 'package:omni_accelerant/src/camera/local_camera_api.dart';

/// The native builds' camera is OxidANT's, behind `RustWebcamView`; this one only refuses.
LocalCamera createLocalCamera() => const _NoBrowserCamera();

class _NoBrowserCamera implements LocalCamera {
  const _NoBrowserCamera();

  @override
  CameraRefusal? get unavailable => CameraRefusal.unsupported;

  @override
  String get viewType => '';

  @override
  Future<List<CameraDevice>> list() async => const <CameraDevice>[];

  @override
  Future<CameraSize> open(String? deviceId) async => throw const CameraRefused(
    CameraRefusal.unsupported,
    'no browser camera in this build',
  );

  @override
  Future<CameraFrame?> grab() async => null;

  @override
  Future<void> close() async {}
}
