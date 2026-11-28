import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:omni_accelerant/Pages/ImageDetectionPage/detection_view.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/camera/local_camera.dart';
import 'package:omni_accelerant/src/inference/inference_backend.dart';

/// Live detection on the visitor's own camera: one frame at a time to the inference worker, its boxes over the video.
class CameraDetectionView extends StatefulWidget {
  const CameraDetectionView({
    super.key,
    required this.backend,
    this.camera,
    this.threshold = 0.4,
    this.video,
  });

  final InferenceBackend backend;

  /// Injected by widget tests; production makes the browser's.
  final LocalCamera? camera;
  final double threshold;

  /// Injected by widget tests, which have no platform view; production shows the camera's `<video>`.
  final Widget? video;

  @override
  State<CameraDetectionView> createState() => _CameraDetectionViewState();
}

class _CameraDetectionViewState extends State<CameraDetectionView> {
  late final LocalCamera _camera = widget.camera ?? createLocalCamera();
  final FrameRate _rate = FrameRate();
  final Stopwatch _clock = Stopwatch()..start();
  List<CameraDevice> _devices = const [];
  String? _deviceId;
  CameraSize? _size;
  CameraRefused? _refused;
  InferenceProbe? _probe;
  ImageDetection? _detection;
  bool _running = false;

  @override
  void dispose() {
    _running = false;
    unawaited(_camera.close());
    super.dispose();
  }

  Future<void> _start([String? deviceId]) async {
    final unavailable = _camera.unavailable;
    if (unavailable != null) {
      setState(() => _refused = CameraRefused(unavailable));
      return;
    }
    _running = false;
    try {
      final size = await _camera.open(deviceId);
      final devices = await _camera.list();
      if (!mounted) return;
      setState(() {
        _size = size;
        _devices = devices;
        _deviceId = deviceId ?? (devices.isEmpty ? null : devices.first.id);
        _refused = null;
        _rate.reset();
      });
    } on CameraRefused catch (refused) {
      if (mounted) setState(() => _refused = refused);
      return;
    }
    _running = true;
    unawaited(_loop());
  }

  // The next frame goes only after the last answer, so a slow build lowers the rate instead of queueing frames.
  Future<void> _loop() async {
    while (_running && mounted) {
      final frame = await _camera.grab();
      if (frame == null) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        continue;
      }
      final probe = await widget.backend.detectFrame(
        frame,
        threshold: widget.threshold,
      );
      if (!_running || !mounted) return;
      setState(() {
        _probe = probe;
        if (probe.detection != null) {
          _detection = probe.detection;
          _rate.add(_clock.elapsed);
        } else {
          _running = false;
        }
      });
    }
  }

  Future<void> _stop() async {
    _running = false;
    await _camera.close();
    if (mounted) setState(() => _size = null);
  }

  String _refusalText(AppLocalizations l10n, CameraRefused refused) =>
      switch (refused.reason) {
        CameraRefusal.insecureContext => l10n.cameraRefusedInsecure,
        CameraRefusal.unsupported => l10n.cameraRefusedUnsupported,
        CameraRefusal.denied => l10n.cameraRefusedDenied,
        CameraRefusal.noCamera => l10n.cameraRefusedNoCamera,
        CameraRefusal.inUse => l10n.cameraRefusedInUse,
        CameraRefusal.overconstrained => l10n.cameraRefusedOverconstrained,
        CameraRefusal.other => l10n.cameraRefusedOther(refused.message),
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final size = _size;
    final refused = _refused;
    final detection = _detection;
    final failed = _probe?.errorCode;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (size == null)
              FilledButton.icon(
                key: const Key('camera-start'),
                onPressed: () => _start(),
                icon: const Icon(Icons.videocam_outlined),
                label: Text(l10n.cameraDetectionStart),
              )
            else
              OutlinedButton.icon(
                key: const Key('camera-stop'),
                onPressed: _stop,
                icon: const Icon(Icons.videocam_off_outlined),
                label: Text(l10n.cameraDetectionStop),
              ),
            if (size != null && _devices.length > 1)
              DropdownButton<String>(
                key: const Key('camera-device'),
                value: _deviceId,
                items: [
                  for (final device in _devices)
                    DropdownMenuItem(
                      value: device.id,
                      child: Text(device.name),
                    ),
                ],
                onChanged: (id) => _start(id),
              ),
          ],
        ),
        if (refused != null) ...[
          const SizedBox(height: 8),
          Text(key: const Key('camera-refused'), _refusalText(l10n, refused)),
        ],
        if (size != null) ...[
          const SizedBox(height: 12),
          AspectRatio(
            aspectRatio: size.height > 0 ? size.width / size.height : 4 / 3,
            child: Stack(
              fit: StackFit.expand,
              children: [
                widget.video ?? HtmlElementView(viewType: _camera.viewType),
                if (detection != null) DetectionBoxes(result: detection),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            key: const Key('camera-rate'),
            l10n.cameraDetectionRate(
              _rate.fps.toStringAsFixed(1),
              (detection?.totalMs ?? 0).round(),
              detection?.detections.length ?? 0,
            ),
          ),
          if (failed != null)
            Text(
              key: const Key('camera-failed'),
              '$failed: ${_probe?.errorMessage ?? ''}',
            ),
        ],
      ],
    );
  }
}
