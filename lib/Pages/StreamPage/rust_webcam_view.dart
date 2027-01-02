import 'dart:async';

import 'package:anthology/Widgets/Detection/class_names.dart';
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

/// What went wrong, in the language the page has when it is drawn.
typedef _Fault = String Function(AppLocalizations l10n);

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
  _Fault? _error;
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

  bool _useTestSource = false;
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
      _error = (l10n) => l10n.cameraNoClassNames('$e');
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
      setState(
        () => _error = (l10n) => l10n.cameraNoTexture(e.message ?? e.code),
      );
    }
  }

  Future<void> _refreshCameras() async {
    setState(() => _listing = true);
    try {
      final cameras = await listCameras();
      if (!mounted) return;
      setState(() {
        _cameras = cameras;
        _error = cameras.isEmpty ? (l10n) => l10n.cameraNoneFound : null;
        // A camera unplugged since the last listing is no selection any more.
        if (!cameras.any((c) => c.index == _selectedCameraIndex)) {
          _selectedCameraIndex = cameras.isEmpty ? null : cameras.first.index;
        }
        _useTestSource = cameras.isEmpty;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = (l10n) => l10n.cameraListFailed('$e'));
    } finally {
      if (mounted) setState(() => _listing = false);
    }
  }

  Future<void> _start() async {
    final int? textureId = _textureId;
    if (textureId == null) {
      setState(() => _error = (l10n) => l10n.cameraNotReady);
      return;
    }
    if (!_useTestSource && _cameras.isEmpty) {
      if (_listing) return;
      await _refreshCameras();
      if (!mounted || _cameras.isEmpty) return;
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
        if (_events++ == 0) setState(() {});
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
        _ended(error: (_) => '$e');
      },
      onDone: () {
        if (!mounted) return;
        // A start the core refused closes the stream without an event; its reason is in the log.
        _ended(
          error: _events == 0 && _error == null
              ? (l10n) => l10n.cameraEndedEarly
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
  void _ended({_Fault? error}) {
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
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        if (_error case final _Fault error) StatusNotice.error(error(l10n)),
        // Under the picture a window of the usual height hid them, and the page was an empty field.
        _buildSource(l10n),
        _buildVideoArea(l10n),
        _buildStats(),
        _buildSettings(l10n),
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

  String _label(int id) => id >= 0 && id < _labels.length
      ? className(_labels[id], Localizations.localeOf(context).languageCode)
      : '$id';

  Widget _buildVideoArea(AppLocalizations l10n) {
    final int? textureId = _textureId;
    return Container(
      constraints: BoxConstraints(
        maxWidth: 960,
        maxHeight: MediaQuery.sizeOf(context).height * 0.6,
      ),
      decoration: BoxDecoration(border: Border.all(color: Colors.grey)),
      child: textureId == null
          ? AspectRatio(
              aspectRatio: DetectionFrame.aspectOf(widget.width, widget.height),
              child: const Center(child: CircularProgressIndicator()),
            )
          : DetectionFrame(
              aspectRatio: DetectionFrame.aspectOf(widget.width, widget.height),
              picture: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  Texture(textureId: textureId),
                  // A texture without a frame is a plain coloured field.
                  if (_events == 0) _buildNoPicture(l10n),
                ],
              ),
              overlay: LiveDetectionOverlay(frame: _boxes),
            ),
    );
  }

  Widget _buildNoPicture(AppLocalizations l10n) {
    final ThemeData theme = Theme.of(context);
    return ColoredBox(
      color: theme.colorScheme.surfaceContainerHighest,
      child: Center(
        child: _running
            ? const CircularProgressIndicator()
            : Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  l10n.cameraStartHint,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge,
                ),
              ),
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

  /// What the picture comes from, and its start and stop.
  Widget _buildSource(AppLocalizations l10n) => Wrap(
    spacing: 10,
    runSpacing: 10,
    alignment: WrapAlignment.center,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      ChoiceChip(
        label: Text(l10n.webcamSource),
        selected: !_useTestSource,
        onSelected: (v) {
          setState(() => _useTestSource = false);
          if (_cameras.isEmpty && !_listing) unawaited(_refreshCameras());
        },
      ),
      ChoiceChip(
        label: Text(l10n.testPatternSource),
        selected: _useTestSource,
        onSelected: (v) => setState(() => _useTestSource = true),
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
      IconButton(
        tooltip: l10n.streamRefreshCameras,
        icon: const Icon(Icons.refresh),
        // One device monitor at a time; a listing takes about a second.
        onPressed: _listing ? null : _refreshCameras,
      ),
      FilledButton.icon(
        icon: const Icon(Icons.play_arrow),
        label: Text(l10n.startButton),
        onPressed: _running || _listing ? null : _start,
      ),
      OutlinedButton.icon(
        icon: const Icon(Icons.stop),
        label: Text(l10n.stopButton),
        onPressed: _running ? _stop : null,
      ),
    ],
  );

  /// The model, where it runs and what it looks for.
  Widget _buildSettings(AppLocalizations l10n) => Column(
    spacing: 8,
    children: [
      DetectionControls(
        settings: _control,
        labels: _labels,
        classesEnabled: !_running,
      ),
      ExecutionProviderPicker(
        providers: _providers,
        offered: (p) => p.detectorDevices,
        value: _control.device,
        label: l10n.detectionDevice,
        probeTooltip: l10n.epProbe,
        autoLabel: l10n.cameraDeviceAutomatic,
        enabled: !_running,
        onChanged: (String device) =>
            setState(() => _control.remember(device: device)),
      ),
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: TextField(
          controller: _modelPathController,
          onChanged: (String path) => _control.modelPath = path.trim(),
          decoration: InputDecoration(
            labelText: l10n.detectionModelPath,
            hintText: l10n.detectionModelPathHint,
            isDense: true,
            border: const OutlineInputBorder(),
          ),
        ),
      ),
    ],
  );
}
