import 'dart:async';

import 'package:anthology/Widgets/Status/status_widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:kataglyphis_native_inference/kataglyphis_native_inference.dart';
// PlatformInt64Util: i64 is `int` natively and `BigInt` on web — AGENTS.md § 4.
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';

import 'package:omni_accelerant/Pages/StreamPage/webcam_control.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:anthology/Widgets/Detection/detection_frame.dart';
import 'package:omni_accelerant/src/camera_view/detection_controls.dart';
import 'package:anthology/Widgets/Detection/detection_overlay.dart';
import 'package:omni_accelerant/src/camera_view/detection_stats.dart';
import 'package:omni_accelerant/src/inference/execution_providers.dart';
import 'package:omni_accelerant/src/rust/api/onnx.dart';
import 'package:omni_accelerant/src/rust/api/webcam.dart';
import 'package:omni_accelerant/src/profiling/profiling_recorder.dart';

/// What the newest inference event said; empty while no session runs.
@immutable
class _Live {
  final int detections;
  final double fps;
  final double inferenceMs;

  /// The backend and execution provider the last session ran on.
  final String? provider;

  const _Live({
    this.detections = 0,
    this.fps = 0,
    this.inferenceMs = 0,
    this.provider,
  });

  /// No boxes and no rates, on the same provider.
  _Live cleared() => _Live(provider: provider);
}

/// Rust-driven webcam inference view; frames reach the [Texture] natively, only detections cross the bridge.
class RustWebcamView extends StatefulWidget {
  /// Capture/texture size.
  final int width;
  final int height;

  /// A running session without an event for this long says so instead of showing its last numbers.
  static const Duration stallAfter = Duration(seconds: 5);

  /// Shared with the agent's acts; tests hand in their own.
  final WebcamControl? control;

  /// What the device picker offers; tests hand in a fake probe.
  final ExecutionProviders? providers;

  const RustWebcamView({
    super.key,
    this.width = 1280,
    this.height = 720,
    this.control,
    this.providers,
  });

  @override
  State<RustWebcamView> createState() => _RustWebcamViewState();
}

class _RustWebcamViewState extends State<RustWebcamView> implements WebcamHost {
  late final WebcamControl _control = widget.control ?? WebcamControl.instance;
  late final ExecutionProviders _providers =
      widget.providers ?? ExecutionProviders.instance;

  int? _textureId;
  String? _error;
  bool _running = false;

  StreamSubscription<DetectionEvent>? _subscription;
  // Notifiers, not setState: an event per inferred frame would rebuild the whole form.
  final ValueNotifier<_Live> _live = ValueNotifier<_Live>(const _Live());
  late final ValueNotifier<OverlayFrame> _boxes = ValueNotifier<OverlayFrame>(
    OverlayFrame.empty(_source),
  );
  Timer? _stallTimer;
  bool _stalled = false;
  int _events = 0;

  List<String> _labels = const [];

  bool _useTestSource = true;
  List<CameraDesc> _cameras = const [];
  int? _selectedCameraIndex;
  bool _listing = false;

  late final TextEditingController _modelPathController = TextEditingController(
    text: _control.modelPath,
  );

  Size get _source => Size(widget.width.toDouble(), widget.height.toDouble());

  @override
  bool get running => _running;

  @override
  void start() {
    if (mounted) _start();
  }

  @override
  void stop() {
    if (mounted) _stop();
  }

  @override
  void applySettings() {
    if (!mounted) return;
    if (_running) _start();
  }

  @override
  void initState() {
    super.initState();
    _control.attach(this);
    _createTexture();
    try {
      _labels = detectorLabels();
    } catch (e) {
      _error = 'Class names unavailable: $e';
    }
  }

  Future<void> _createTexture() async {
    try {
      final int? id = await NativeInferenceChannel.create(
        widget.width,
        widget.height,
      );
      if (!mounted) return;
      setState(() => _textureId = id);
    } on PlatformException catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Texture creation failed: ${e.message}');
    }
  }

  Future<void> _refreshCameras() async {
    setState(() => _listing = true);
    try {
      final cameras = await listCameras();
      if (!mounted) return;
      setState(() {
        _cameras = cameras;
        _error = cameras.isEmpty ? 'No camera found' : null;
        // A camera unplugged since the last listing is no selection any more.
        if (!cameras.any((c) => c.index == _selectedCameraIndex)) {
          _selectedCameraIndex = cameras.isEmpty ? null : cameras.first.index;
        }
        _useTestSource = cameras.isEmpty;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Camera enumeration failed: $e');
    } finally {
      if (mounted) setState(() => _listing = false);
    }
  }

  void _start() {
    final int? textureId = _textureId;
    if (textureId == null) {
      setState(() => _error = 'No texture yet — cannot start');
      return;
    }
    _stop();

    final stream = startWebcamInference(
      config: WebcamStreamConfig(
        useTestSource: _useTestSource,
        deviceIndex: _useTestSource ? null : _selectedCameraIndex,
        width: widget.width,
        height: widget.height,
        framerate: 30,
        modelPath: _control.modelPath,
        scoreThreshold: _control.scoreThreshold,
        device: _control.device,
        classes: Int64List.fromList(_control.classes),
        textureId: PlatformInt64Util.from(textureId),
      ),
    );
    _events = 0;
    _subscription = stream.listen(
      (event) {
        if (!mounted) return;
        _events++;
        if (profilingAvailable) {
          ProfilingRecorder.instance.addDetection(
            event.inferenceMs,
            frame: event.frameSequence.toInt(),
            fps: event.fps,
            detections: event.detections.length,
          );
        }
        _boxes.value = _overlayOf(event.detections);
        _live.value = _Live(
          detections: event.detections.length,
          fps: event.fps,
          inferenceMs: event.inferenceMs,
          provider: event.model.isEmpty
              ? '${event.backend} on ${event.executionProvider}'
              : '${event.backend} on ${event.executionProvider} · ${event.model}',
        );
        _armStallTimer();
        if (_stalled) setState(() => _stalled = false);
      },
      onError: (Object e) {
        if (!mounted) return;
        _ended(error: '$e');
      },
      onDone: () {
        if (!mounted) return;
        // A start the core refused closes the stream without an event; its reason is in the log.
        _ended(
          error: _events == 0 && _error == null
              ? 'The session ended before its first frame; check the model and the camera'
              : _error,
        );
      },
    );
    _armStallTimer();
    setState(() {
      _running = true;
      _stalled = false;
      _error = null;
    });
  }

  void _armStallTimer() {
    _stallTimer?.cancel();
    _stallTimer = Timer(RustWebcamView.stallAfter, () {
      if (!mounted || !_running) return;
      _live.value = _live.value.cleared();
      _boxes.value = OverlayFrame.empty(_source);
      setState(() => _stalled = true);
    });
  }

  /// The session is over: no boxes or rates of it stay on screen beside "Stopped".
  void _ended({String? error}) {
    _stallTimer?.cancel();
    _live.value = _live.value.cleared();
    _boxes.value = OverlayFrame.empty(_source);
    setState(() {
      _running = false;
      _stalled = false;
      _error = error;
    });
  }

  void _stop() {
    _release();
    if (_running) _ended(error: _error);
  }

  /// Stops the core's session and drops its stream, without touching the UI.
  void _release() {
    stopWebcamInference();
    _stallTimer?.cancel();
    _subscription?.cancel();
    _subscription = null;
  }

  @override
  void dispose() {
    // No setState from here: the element is already defunct, so _stop's rebuild failed an assertion.
    _control.detach(this);
    _release();
    _live.dispose();
    _boxes.dispose();
    _modelPathController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_error != null) StatusNotice.error(_error!),
        _buildVideoArea(),
        const SizedBox(height: 8),
        _buildStats(),
        const SizedBox(height: 8),
        _buildControls(),
      ],
    );
  }

  /// The core's boxes, by class id, as the shared overlay draws them.
  OverlayFrame _overlayOf(List<DetectionBox> detections) => OverlayFrame(
    source: _source,
    boxes: <OverlayBox>[
      for (final DetectionBox d in detections)
        OverlayBox(
          rect: Rect.fromLTRB(d.x1, d.y1, d.x2, d.y2),
          classId: d.classId.toInt(),
          label: _label(d.classId.toInt()),
          score: d.score,
        ),
    ],
  );

  String _label(int id) => id >= 0 && id < _labels.length ? _labels[id] : '$id';

  Widget _buildVideoArea() {
    final int? textureId = _textureId;
    return Container(
      constraints: const BoxConstraints(maxWidth: 960),
      decoration: BoxDecoration(border: Border.all(color: Colors.grey)),
      child: textureId == null
          ? AspectRatio(
              aspectRatio: DetectionFrame.aspectOf(widget.width, widget.height),
              child: const Center(child: CircularProgressIndicator()),
            )
          : DetectionFrame(
              aspectRatio: DetectionFrame.aspectOf(widget.width, widget.height),
              picture: Texture(textureId: textureId),
              overlay: LiveDetectionOverlay(frame: _boxes),
            ),
    );
  }

  Widget _buildStats() => ValueListenableBuilder<_Live>(
    valueListenable: _live,
    builder: (BuildContext context, _Live live, _) => DetectionStats(
      // Before the first frame the model still loads; MIGraphX's first compile takes minutes.
      state: _stalled
          ? (_events == 0 ? CameraRunState.preparing : CameraRunState.stalled)
          : _running
          ? CameraRunState.running
          : CameraRunState.stopped,
      stalledFor: RustWebcamView.stallAfter,
      fps: live.fps,
      ms: live.inferenceMs,
      count: live.detections,
      engine: live.provider,
    ),
  );

  Widget _buildControls() {
    return Column(
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 10,
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ChoiceChip(
              label: Text(AppLocalizations.of(context)!.testPatternSource),
              selected: _useTestSource,
              onSelected: (v) => setState(() => _useTestSource = true),
            ),
            ChoiceChip(
              label: Text(AppLocalizations.of(context)!.webcamSource),
              selected: !_useTestSource,
              onSelected: (v) {
                if (_cameras.isEmpty) {
                  if (!_listing) unawaited(_refreshCameras());
                } else {
                  setState(() => _useTestSource = false);
                }
              },
            ),
            if (!_useTestSource && _cameras.isNotEmpty)
              DropdownButton<int>(
                value: _selectedCameraIndex,
                items: _cameras
                    .map(
                      (c) => DropdownMenuItem<int>(
                        value: c.index,
                        child: Text('${c.index}: ${c.name}'),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => _selectedCameraIndex = v),
              ),
            ExecutionProviderPicker(
              providers: _providers,
              offered: (p) => p.detectorDevices,
              value: _control.device,
              label: AppLocalizations.of(context)!.detectionDevice,
              probeTooltip: AppLocalizations.of(context)!.epProbe,
              autoLabel: AppLocalizations.of(context)!.cameraDeviceAutomatic,
              enabled: !_running,
              onChanged: (String device) =>
                  setState(() => _control.remember(device: device)),
            ),
            IconButton(
              tooltip: AppLocalizations.of(context)!.streamRefreshCameras,
              icon: const Icon(Icons.refresh),
              // One device monitor at a time; a listing takes about a second.
              onPressed: _listing ? null : _refreshCameras,
            ),
          ],
        ),
        const SizedBox(height: 8),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: TextField(
            controller: _modelPathController,
            onChanged: (String path) => _control.modelPath = path.trim(),
            decoration: InputDecoration(
              labelText: AppLocalizations.of(context)!.detectionModelPath,
              hintText: AppLocalizations.of(context)!.detectionModelPathHint,
              isDense: true,
              border: const OutlineInputBorder(),
            ),
          ),
        ),
        const SizedBox(height: 8),
        DetectionControls(
          settings: _control,
          labels: _labels,
          classesEnabled: !_running,
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 10,
          children: [
            ElevatedButton.icon(
              icon: const Icon(Icons.play_arrow),
              label: Text(AppLocalizations.of(context)!.startButton),
              onPressed: _running ? null : _start,
            ),
            ElevatedButton.icon(
              icon: const Icon(Icons.stop),
              label: Text(AppLocalizations.of(context)!.stopButton),
              onPressed: _running ? _stop : null,
            ),
          ],
        ),
      ],
    );
  }
}
