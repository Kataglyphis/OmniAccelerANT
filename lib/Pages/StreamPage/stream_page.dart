import 'dart:async';

import 'package:anthology/Widgets/Status/status_widgets.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:kataglyphis_native_inference/kataglyphis_native_inference.dart';
import 'package:anthology/Pages/Footer/footer.dart';
import 'package:anthology/Layout/ResponsiveDesign/single_page.dart';
import 'package:anthology/app_attributes.dart';
import 'package:omni_accelerant/src/camera_view/detection_controls.dart';
import 'package:omni_accelerant/src/camera_view/detection_frame.dart';
import 'package:omni_accelerant/src/camera_view/detection_overlay.dart';
import 'package:omni_accelerant/src/camera_view/detection_stats.dart';
import 'package:omni_accelerant/settings/webrtc_settings.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/developer_demos.dart';
import 'package:omni_accelerant/src/inference/execution_providers.dart';
import 'package:omni_accelerant/Pages/StreamPage/android_frame_detection.dart';
import 'package:omni_accelerant/src/rust/api/onnx.dart' show detectorLabels;
import 'package:omni_accelerant/Pages/StreamPage/gstreamer_pipeline.dart';
import 'package:omni_accelerant/Pages/StreamPage/plugin_pipeline_controller.dart';
import 'package:omni_accelerant/Pages/StreamPage/webcam_control.dart';
import 'package:permission_handler/permission_handler.dart';

// Stub on native, the WebRTC view on web.
import 'package:omni_accelerant/Pages/StreamPage/webrtc_view_stub.dart'
    if (dart.library.js_interop) 'package:omni_accelerant/Pages/StreamPage/webrtc_view.dart'
    as webrtc_import;
import 'package:omni_accelerant/Pages/StreamPage/browser_camera_section.dart';
import 'package:omni_accelerant/Pages/StreamPage/rust_webcam_view.dart';
import 'package:omni_accelerant/Pages/StreamPage/observant_panels.dart';
// The address field on the web, nothing on native.
import 'package:omni_accelerant/Pages/StreamPage/observant_api_stub.dart'
    if (dart.library.js_interop) 'package:omni_accelerant/Pages/StreamPage/observant_api_web.dart';

// Constants

/// Maximum width constraint for WebRTC view container.
const double kWebRTCMaxWidth = 800.0;

/// Maximum height constraint for WebRTC view container.
const double kWebRTCMaxHeight = 600.0;

/// ObservANT's 640x480: a box of the stream's shape leaves no empty band above and below it on a phone.
const double kWebRTCAspectRatio = 4 / 3;

/// Border width for video containers.
const double kVideoBorderWidth = 2.0;

/// Border radius for WebRTC view container.
const double kWebRTCBorderRadius = 8.0;

// StreamPage Widget

/// Video stream page: WebRTC on web, the Rust webcam on Windows and Linux, the plugin's GStreamer texture on Android.
class StreamPage extends StatefulWidget {
  /// The application-wide attributes for theming and layout.
  final AppAttributes appAttributes;

  /// The footer widget to display at the bottom of the page.
  final Footer footer;

  /// WebRTC and video configuration settings.
  final WebRTCSettings webrtcSettings;

  const StreamPage({
    super.key,
    required this.appAttributes,
    required this.footer,
    required this.webrtcSettings,
  });

  @override
  State<StatefulWidget> createState() => StreamPageState();
}

/// Why the Android start stopped before a picture: each cause has its own message and its own way back.
enum _StartProblem { permission, permissionForever, texture }

/// State for [StreamPage] managing native texture and playback.
class StreamPageState extends State<StreamPage> with WidgetsBindingObserver {
  // Native GStreamer setup
  static const MethodChannel channel = NativeInferenceChannel.channel;

  /// The start's texture; Retry and a return to the app start again with a new one.
  late Future<int?> textureId;

  // Texture dimensions from settings
  int get textureWidth => widget.webrtcSettings.texture.width;
  int get textureHeight => widget.webrtcSettings.texture.height;

  /// Android's detector on the plugin's frames (TP-W5.3); it runs while the picture plays.
  final AndroidFrameDetection _detection = AndroidFrameDetection(
    settings: WebcamControl.instance,
    device: () => WebcamControl.instance.device,
  );

  /// Android's pipeline on the plugin; no other platform plays one.
  late final PluginPipelineController _pipeline = PluginPipelineController(
    sources: sourceCandidatesFor(defaultTargetPlatform),
    launchLine: (String source) => _pipelineBuilder.build(source),
  )..addListener(_pipelineChanged);

  /// Class names for Android's boxes and class picker; empty without the Rust core, as in a layout test.
  List<String> _labels = const <String>[];

  _StartProblem? _startProblem;
  String _textureFailure = '';

  // Android settings from webrtcSettings
  int get _androidWidth => widget.webrtcSettings.android.width;
  int get _androidHeight => widget.webrtcSettings.android.height;
  int get _androidFps => widget.webrtcSettings.android.fps;

  int get _targetTextureWidth => _isAndroid ? _androidWidth : textureWidth;
  int get _targetTextureHeight => _isAndroid ? _androidHeight : textureHeight;

  bool get _isWindows => defaultTargetPlatform == TargetPlatform.windows;
  bool get _isLinux => defaultTargetPlatform == TargetPlatform.linux;

  /// The target decides: the Rust core drives the webcam on Windows and Linux.
  bool get _useRustWebcam => _isWindows || _isLinux;

  /// Android, where the Rust webcam cannot run, plays the plugin's own GStreamer pipeline; macOS is no target.
  bool get _usePluginPipeline => !kIsWeb && _isAndroid;

  bool get _isAndroid => defaultTargetPlatform == TargetPlatform.android;

  /// Creates a pipeline builder configured for the current platform.
  GStreamerPipelineBuilder get _pipelineBuilder => GStreamerPipelineBuilder(
    width: _isAndroid ? _androidWidth : textureWidth,
    height: _isAndroid ? _androidHeight : textureHeight,
    fps: _isAndroid ? _androidFps : kDefaultFramerate,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (_usePluginPipeline) _loadLabels();
    textureId = _initNativeIfNeeded();
  }

  void _loadLabels() {
    try {
      _labels = detectorLabels();
    } catch (error) {
      debugPrint('Class names unavailable: $error');
    }
  }

  /// Back on the screen the picture goes on, and a start the permission stopped is tried again.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_usePluginPipeline) return;
    if (state == AppLifecycleState.paused) _pipeline.background();
    // Every return passes through here; `resumed` needs the focus, which another app can keep in a split screen.
    if (state == AppLifecycleState.inactive) _pipeline.foreground();
    if (state == AppLifecycleState.resumed && _startProblem != null) {
      _retryStart();
    }
  }

  void _retryStart() {
    setState(() {
      _startProblem = null;
      textureId = _initNativeIfNeeded();
    });
  }

  void _pipelineChanged() {
    if (_pipeline.phase == PluginPipelinePhase.playing) {
      unawaited(_detection.start());
    } else {
      _detection.stop();
    }
    setState(() {});
  }

  Future<int?> _initNativeIfNeeded() async {
    // The Rust view creates the plugin's single texture itself; a second create would race it.
    if (!_usePluginPipeline) return null;

    if (_isAndroid) {
      final bool granted = await _ensureCameraPermission();
      if (!granted) return null;
    }

    return _initializeNative();
  }

  Future<bool> _ensureCameraPermission() async {
    final PermissionStatus status = await Permission.camera.request();

    if (status.isGranted) return true;

    // The settings open only from their button: opening them on every start trapped a user who had said no.
    if (mounted) {
      setState(() {
        _startProblem = status.isPermanentlyDenied
            ? _StartProblem.permissionForever
            : _StartProblem.permission;
      });
    }
    return false;
  }

  Future<int?> _initializeNative() {
    return NativeInferenceChannel.create(
          _targetTextureWidth,
          _targetTextureHeight,
        )
        .then((id) async {
          if (id == null) {
            _textureFailed('the plugin answered no texture id');
            return null;
          }
          if (mounted) await _pipeline.start(_pipeline.sources.first);
          return id;
        })
        .catchError((Object e) {
          debugPrint('create texture error: $e');
          _textureFailed('$e');
          return null;
        });
  }

  void _textureFailed(String reason) {
    if (!mounted) return;
    setState(() {
      _startProblem = _StartProblem.texture;
      _textureFailure = reason;
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _detection.dispose();
    if (_usePluginPipeline) _pipeline.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Web: full WebRTC view
    if (kIsWeb) {
      return _buildWebView();
    }

    if (_useRustWebcam) {
      return _buildRustWebcamPage();
    }

    if (_usePluginPipeline) {
      return _buildNativeView();
    }

    // Fallback for other platforms: WebRTC stub view
    return _buildWebView();
  }

  Widget _buildRustWebcamPage() {
    return SinglePage(
      footer: widget.footer,
      appAttributes: widget.appAttributes,
      showMediumSizeLayout: widget.appAttributes.showMediumSizeLayout,
      showLargeSizeLayout: widget.appAttributes.showLargeSizeLayout,
      children: [
        Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 10,
            children: [
              _buildSectionTitle('Webcam Live Inference (Rust)'),
              RustWebcamView(width: textureWidth, height: textureHeight),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildWebView() {
    return SinglePage(
      footer: widget.footer,
      appAttributes: widget.appAttributes,
      showMediumSizeLayout: widget.appAttributes.showMediumSizeLayout,
      showLargeSizeLayout: widget.appAttributes.showLargeSizeLayout,
      children: [
        Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 10,
            children: [
              if (remoteObservantPanel() case final Widget panel) panel,
              _buildWebRTCContainer(
                child: webrtc_import.buildWebRTCView(
                  settings: widget.webrtcSettings,
                  producerIdToConsume: null,
                ),
              ),
              const SizedBox(height: 20),
              // TP-W5.2: the visitor's own camera sits on the camera page, beside the remote one.
              if (kIsWeb) ...[
                const BrowserCameraSection(),
                const SizedBox(height: 20),
              ],
              ...observantPanels(own: true),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildWebRTCContainer({required Widget child}) {
    return Container(
      constraints: const BoxConstraints(
        maxWidth: kWebRTCMaxWidth,
        maxHeight: kWebRTCMaxHeight,
      ),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey, width: kVideoBorderWidth),
        borderRadius: BorderRadius.circular(kWebRTCBorderRadius),
      ),
      // ObservANT draws its boxes into the picture, so its frame has no overlay.
      child: DetectionFrame(aspectRatio: kWebRTCAspectRatio, picture: child),
    );
  }

  Widget _buildNativeView() {
    return SinglePage(
      footer: widget.footer,
      appAttributes: widget.appAttributes,
      showMediumSizeLayout: widget.appAttributes.showMediumSizeLayout,
      showLargeSizeLayout: widget.appAttributes.showLargeSizeLayout,
      children: [
        Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 10,
            children: <Widget>[
              if (_pipeline.problem case final PluginPipelineProblem problem)
                _buildErrorMessage(_problemText(problem)),
              if (_pipeline.phase == PluginPipelinePhase.failed)
                _buildRetry(_pipeline.start),
              _buildTextureWidget(),
              _buildPlaybackStatus(),
              _buildDetectionStatus(),
              if (_labels.isNotEmpty) ...<Widget>[
                DetectionControls(
                  settings: WebcamControl.instance,
                  labels: _labels,
                ),
                _buildDevicePicker(),
              ],
              if (developerDemos) ...<Widget>[
                const Divider(),
                _buildSectionTitle('GStreamer Controls'),
                _buildPlaybackControls(),
              ],
              const Divider(),
              _buildSectionTitle('Video Sources'),
              _buildVideoSourceButtons(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildErrorMessage(String message) => StatusNotice.error(message);

  Widget _buildRetry(VoidCallback retry) => ElevatedButton(
    onPressed: retry,
    child: Text(AppLocalizations.of(context)!.retryButton),
  );

  String _problemText(PluginPipelineProblem problem) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    return switch (problem.fault) {
      // Every source tried is named; the detail is only the last failure.
      PluginPipelineFault.noSource => l10n.streamNoSourceWorked(
        _pipeline.sources.join(', '),
        problem.detail,
      ),
      PluginPipelineFault.source => l10n.streamSourceFailed(problem.detail),
      PluginPipelineFault.command => l10n.streamCommandFailed(problem.detail),
      PluginPipelineFault.died => l10n.streamDied(problem.detail),
    };
  }

  Widget _buildTextureWidget() {
    return FutureBuilder<int?>(
      future: textureId,
      builder: (BuildContext context, AsyncSnapshot<int?> snapshot) {
        final bool rotateAndroidRight = _isAndroid;
        final double displayWidth =
            (rotateAndroidRight ? _targetTextureHeight : _targetTextureWidth)
                .toDouble();
        final double displayHeight =
            (rotateAndroidRight ? _targetTextureWidth : _targetTextureHeight)
                .toDouble();

        if (snapshot.connectionState == ConnectionState.waiting) {
          return SizedBox(
            width: displayWidth,
            height: displayHeight,
            child: const Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError || snapshot.data == null) {
          return _buildStartFailure();
        }

        return Container(
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey, width: kVideoBorderWidth),
          ),
          child: SizedBox(
            width: displayWidth,
            height: displayHeight,
            child: rotateAndroidRight
                ? RotatedBox(
                    quarterTurns: 1,
                    child: _textureWithBoxes(snapshot.data!),
                  )
                : _textureWithBoxes(snapshot.data!),
          ),
        );
      },
    );
  }

  /// The picture and, in its own layer, the boxes of the last detected frame, scaled from that frame's pixels.
  Widget _textureWithBoxes(int id) => Stack(
    fit: StackFit.expand,
    children: <Widget>[
      Texture(textureId: id),
      RepaintBoundary(
        child: ValueListenableBuilder<FrameDetections>(
          valueListenable: _detection.live,
          builder: (BuildContext context, FrameDetections live, _) =>
              live.boxes.isEmpty
              ? const SizedBox.shrink()
              : DetectionOverlay(frame: overlayFrameOf(live, _labels)),
        ),
      ),
    ],
  );

  /// What Android's detector runs on, the desktop's picker; the next frame takes the choice.
  Widget _buildDevicePicker() {
    final l10n = AppLocalizations.of(context)!;
    return ExecutionProviderPicker(
      providers: ExecutionProviders.instance,
      offered: (p) => p.detectorDevices,
      value: WebcamControl.instance.device,
      label: l10n.deviceNav,
      probeTooltip: l10n.epProbe,
      onChanged: (String device) =>
          setState(() => WebcamControl.instance.remember(device: device)),
    );
  }

  /// The rate, the time per frame and the engine, as under the desktop's picture, or why nothing detects.
  Widget _buildDetectionStatus() => ValueListenableBuilder<FrameDetections>(
    valueListenable: _detection.live,
    builder: (BuildContext context, FrameDetections live, _) {
      final AppLocalizations l10n = AppLocalizations.of(context)!;
      if (live.noDetector) {
        return Text(
          l10n.streamDetectionNoModel,
          key: const Key('frame-detection'),
        );
      }
      if (live.error case final String error) {
        return Text(
          l10n.streamDetectionOff(error),
          key: const Key('frame-detection'),
        );
      }
      if (live.engine.isEmpty) return const SizedBox.shrink();
      return DetectionStats(
        key: const Key('frame-detection'),
        fps: live.fps,
        ms: live.ms,
        count: live.boxes.length,
        engine: live.engine,
      );
    },
  );

  Widget _buildPlaybackStatus() {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final (String text, StatusTone tone) = switch (_pipeline.phase) {
      PluginPipelinePhase.starting => (l10n.streamStarting, StatusTone.neutral),
      PluginPipelinePhase.playing => (l10n.streamPlaying, StatusTone.success),
      PluginPipelinePhase.paused => (l10n.streamPaused, StatusTone.warning),
      PluginPipelinePhase.idle => (l10n.cameraStopped, StatusTone.warning),
      PluginPipelinePhase.failed => (l10n.cameraStopped, StatusTone.error),
    };
    return Text(
      text,
      key: const Key('playback-status'),
      style: TextStyle(
        fontWeight: FontWeight.bold,
        color: statusColors(context, tone).foreground,
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
    );
  }

  Widget _buildPlaybackControls() {
    final PluginPipelinePhase phase = _pipeline.phase;
    final bool playing = phase == PluginPipelinePhase.playing;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 10,
      children: [
        ElevatedButton.icon(
          icon: Icon(playing ? Icons.pause : Icons.play_arrow),
          label: Text(playing ? 'Pause' : 'Play'),
          onPressed: phase == PluginPipelinePhase.starting
              ? null
              : _pipeline.toggle,
        ),
        ElevatedButton.icon(
          icon: const Icon(Icons.stop),
          label: Text(AppLocalizations.of(context)!.stopButton),
          onPressed: _pipeline.stop,
        ),
      ],
    );
  }

  Widget _buildVideoSourceButtons() {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      alignment: WrapAlignment.center,
      children: [..._buildAndroidSourceButtons()],
    );
  }

  List<Widget> _buildAndroidSourceButtons() {
    return [
      _buildSourceButton(
        icon: Icons.sports_soccer,
        label: 'Test Pattern',
        source: 'videotestsrc',
      ),
      _buildSourceButton(
        icon: Icons.videocam,
        label: 'Camera (ahc2src)',
        source: 'ahc2src',
      ),
      _buildSourceButton(
        icon: Icons.auto_awesome,
        label: 'Auto Camera',
        source: 'autovideosrc',
      ),
    ];
  }

  Widget _buildSourceButton({
    required IconData icon,
    required String label,
    required String source,
  }) {
    return OutlinedButton.icon(
      icon: Icon(icon),
      label: Text(label),
      onPressed: () => _pipeline.start(source),
    );
  }

  /// One message for the cause that stopped the start, a Retry, and for a lasting no the system settings.
  Widget _buildStartFailure() {
    final String message = switch (_startProblem) {
      _StartProblem.permission || _StartProblem.permissionForever =>
        'Camera permission is required to start the stream.',
      _StartProblem.texture =>
        'The video texture could not be created: $_textureFailure',
      null => 'The stream did not start.',
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        _buildErrorMessage(message),
        Wrap(
          spacing: 8,
          children: [
            _buildRetry(_retryStart),
            if (_startProblem == _StartProblem.permissionForever)
              OutlinedButton(
                onPressed: openAppSettings,
                child: Text(AppLocalizations.of(context)!.openSettingsButton),
              ),
          ],
        ),
      ],
    );
  }
}
