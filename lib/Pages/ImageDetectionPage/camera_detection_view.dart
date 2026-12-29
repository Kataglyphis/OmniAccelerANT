import 'dart:async';

import 'package:anthology/Widgets/Detection/detection_stage.dart';
import 'package:anthology/Widgets/stage_start.dart';
import 'package:anthology/Widgets/Status/status_widgets.dart';
import 'package:material_ui/material_ui.dart';

import 'package:omni_accelerant/Pages/ImageDetectionPage/detection_stage.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/l10n/shared_words.dart';
import 'package:omni_accelerant/src/camera/local_camera.dart';
import 'package:omni_accelerant/src/camera_view/detection_controls.dart';
import 'package:anthology/Widgets/Detection/detection_frame.dart';
import 'package:anthology/Widgets/Detection/detection_overlay.dart';
import 'package:omni_accelerant/src/camera_view/detection_settings.dart';
import 'package:omni_accelerant/src/camera_view/detection_stats.dart';
import 'package:omni_accelerant/src/inference/inference_backend.dart';
import 'package:omni_accelerant/src/profiling/profiling_recorder.dart';

/// Live detection on the visitor's own camera: one frame at a time to the inference worker, its boxes over the video.
class CameraDetectionView extends StatefulWidget {
  const CameraDetectionView({
    super.key,
    required this.backend,
    this.camera,
    this.settings,
    this.video,
    this.recorder,
  });

  final InferenceBackend backend;

  /// Injected by widget tests; production makes the browser's.
  final LocalCamera? camera;

  /// The threshold and classes this camera keeps; without one it keeps every class from the start score up.
  final DetectionSettings? settings;

  /// Injected by widget tests, which have no platform view; production shows the camera's `<video>`.
  final Widget? video;

  /// Injected by widget tests; the app records with [ProfilingRecorder.instance].
  final ProfilingRecorder? recorder;

  @override
  State<CameraDetectionView> createState() => _CameraDetectionViewState();
}

class _CameraDetectionViewState extends State<CameraDetectionView> {
  late final LocalCamera _camera = widget.camera ?? createLocalCamera();
  late final DetectionSettings _settings =
      widget.settings ?? DetectionSettings();
  final FrameRate _rate = FrameRate();
  late final ProfilingRecorder _recorder =
      widget.recorder ?? ProfilingRecorder.instance;
  int _frames = 0;
  final Stopwatch _clock = Stopwatch()..start();
  List<CameraDevice> _devices = const [];
  String? _deviceId;
  CameraSize? _size;
  CameraRefused? _refused;
  InferenceProbe? _probe;
  ImageDetection? _detection;
  bool _running = false;
  bool _opening = false;
  // An open and a frame loop belong to one turn; the next start or stop leaves them behind.
  int _turn = 0;
  List<String> _labels = const <String>[];

  @override
  void initState() {
    super.initState();
    _settings.addListener(_redraw);
    unawaited(_loadLabels());
  }

  // An agent act or another view changed the settings: the boxes on screen are filtered anew.
  void _redraw() {
    if (mounted) setState(() {});
  }

  // The filter offers the classes once the worker names them; a refusal leaves it with none to offer.
  Future<void> _loadLabels() async {
    final names = (await widget.backend.classNames()).classNames;
    if (mounted && names.isNotEmpty) setState(() => _labels = names);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The shell keeps a left tab mounted with its tickers off: the camera must not run behind another page.
    if (!TickerMode.valuesOf(context).enabled && (_opening || _size != null)) {
      unawaited(_stop());
    }
  }

  @override
  void dispose() {
    _settings.removeListener(_redraw);
    if (widget.settings == null) _settings.dispose();
    _endTurn();
    unawaited(_camera.close());
    super.dispose();
  }

  void _endTurn() {
    _turn++;
    _running = false;
  }

  Future<void> _start([String? deviceId]) async {
    if (_opening) return;
    final unavailable = _camera.unavailable;
    if (unavailable != null) {
      setState(() => _refused = CameraRefused(unavailable));
      return;
    }
    _endTurn();
    final turn = _turn;
    setState(() => _opening = true);
    try {
      final size = await _camera.open(deviceId);
      final devices = size == null
          ? const <CameraDevice>[]
          : await _camera.list();
      // Left, hidden or stopped while the camera opened: it must not stay on.
      if (size == null || !mounted || turn != _turn) {
        await _camera.close();
        return;
      }
      setState(() {
        _size = size;
        _devices = devices;
        _deviceId = deviceId ?? (devices.isEmpty ? null : devices.first.id);
        _refused = null;
        _rate.reset();
        _running = true;
      });
      unawaited(_loop(turn));
    } on CameraRefused catch (refused) {
      if (mounted && turn == _turn) setState(() => _refused = refused);
    } on Object catch (error) {
      await _camera.close();
      if (mounted && turn == _turn) {
        setState(() {
          _size = null;
          _refused = CameraRefused(CameraRefusal.other, '$error');
        });
      }
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  // The next frame goes only after the last answer, so a slow build lowers the rate instead of queueing frames.
  Future<void> _loop(int turn) async {
    try {
      while (turn == _turn && mounted) {
        final int askedUs = profilingAvailable ? _recorder.now() : 0;
        final frame = await _camera.grab();
        final int grabbedUs = profilingAvailable ? _recorder.now() : 0;
        if (frame == null) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
          continue;
        }
        final probe = await widget.backend.detectFrame(
          frame,
          threshold: _settings.scoreThreshold,
        );
        if (turn != _turn || !mounted) return;
        setState(() {
          _probe = probe;
          if (probe.detection != null) {
            _detection = probe.detection;
            _rate.add(_clock.elapsed);
          } else {
            _endTurn();
          }
        });
        if (profilingAvailable && probe.detection != null) {
          _record(probe.detection!, askedUs, grabbedUs);
        }
      }
    } on Object catch (error) {
      if (turn != _turn || !mounted) return;
      setState(() {
        _endTurn();
        _probe = InferenceProbe.refused('camera', '$error');
      });
    }
  }

  /// The picture's grab, the worker's steps back from its end, and the answer's arrival.
  void _record(ImageDetection detection, int askedUs, int grabbedUs) {
    final int number = _frames++;
    void add(ProfileStep step, int startUs, int endUs) => _recorder.add(
      ProfileSpan(
        step,
        startUs: startUs,
        durationUs: endUs - startUs,
        args: <String, num>{'frame': number},
      ),
    );
    add(ProfileStep.capture, askedUs, grabbedUs);
    if (detection.endedMs case final double endedMs) {
      var endUs = (endedMs * 1000).round();
      for (final (ProfileStep step, String name) in _workerSteps) {
        final int startUs = endUs - (detection.ms[name]! * 1000).round();
        add(step, startUs, endUs);
        endUs = startUs;
      }
    }
    _recorder.addDetection(
      detection.totalMs,
      frame: number,
      fps: _rate.fps,
      detections: detection.detections
          .where((Detection box) => _settings.keeps(box.classId, box.score))
          .length,
    );
  }

  /// `inference_worker.mjs`'s steps for one frame, the last one first.
  static const List<(ProfileStep, String)> _workerSteps =
      <(ProfileStep, String)>[
        (ProfileStep.postprocess, 'postprocess'),
        (ProfileStep.model, 'run'),
        (ProfileStep.preprocess, 'preprocess'),
        (ProfileStep.readBack, 'decode'),
      ];

  Future<void> _stop() async {
    _endTurn();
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
    return Card(
      child: size == null
          ? Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 56),
              child: StageStart(
                icon: Icons.videocam_outlined,
                lines: [l10n.cameraDetectionHint],
                children: [
                  FilledButton(
                    key: const Key('camera-start'),
                    onPressed: _opening ? null : () => _start(),
                    child: Text(l10n.shared.cameraDetectionStart),
                  ),
                  ..._notices(l10n),
                ],
              ),
            )
          : _live(l10n, size),
    );
  }

  Widget _live(AppLocalizations l10n, CameraSize size) {
    final detection = _detection;
    // The class filter applies here: the worker answers every class above the threshold.
    final frame = detection == null
        ? null
        : overlayOf(detection)
              .where((box) => _settings.keeps(box.classId, box.score));
    return StagePair(
      picture: DetectionFrame(
        aspectRatio: DetectionFrame.aspectOf(size.width, size.height),
        picture: widget.video ?? HtmlElementView(viewType: _camera.viewType),
        overlay: frame == null ? null : DetectionOverlay(frame: frame),
      ),
      facts: (beside) => [
        // The first answer waits for the model's download.
        if (_running && detection == null)
          Text(l10n.cameraDetectionLoading)
        else
          DetectionStats(
            state: _running ? CameraRunState.running : CameraRunState.stopped,
            fps: _rate.fps,
            ms: detection?.totalMs ?? 0,
            count: frame?.boxes.length ?? 0,
            engine: detection?.engine,
          ),
        ..._notices(l10n),
        DetectionControls(
          settings: _settings,
          labels: _labels,
          alignment: beside ? WrapAlignment.start : WrapAlignment.center,
          // The worker answers every class; the filter and threshold apply to the next frame.
          onChanged: () => setState(() {}),
        ),
        if (_devices.length > 1)
          DropdownButton<String>(
            key: const Key('camera-device'),
            isExpanded: true,
            value: _deviceId,
            items: [
              for (final device in _devices)
                DropdownMenuItem(value: device.id, child: Text(device.name)),
            ],
            onChanged: _opening ? null : (id) => _start(id),
          ),
        OutlinedButton.icon(
          key: const Key('camera-stop'),
          onPressed: _stop,
          icon: const Icon(Icons.videocam_off_outlined),
          label: Text(l10n.cameraDetectionStop),
        ),
      ],
    );
  }

  /// Why the camera is not on, and why the last frame has no boxes.
  List<Widget> _notices(AppLocalizations l10n) => [
    if (_refused case final CameraRefused refused)
      StatusNotice.error(
        key: const Key('camera-refused'),
        _refusalText(l10n, refused),
      ),
    if (_probe?.errorCode case final String failed)
      StatusNotice.error(
        key: const Key('camera-failed'),
        '$failed: ${_probe?.errorMessage ?? ''}',
      ),
  ];
}
