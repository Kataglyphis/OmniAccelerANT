import 'dart:async';

import 'package:anthology/Widgets/Status/status_widgets.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:kataglyphis_native_inference/kataglyphis_native_inference.dart';
import 'package:anthology/Pages/Footer/footer.dart';
import 'package:anthology/Layout/ResponsiveDesign/single_page.dart';
import 'package:anthology/app_attributes.dart';
import 'package:omni_accelerant/src/camera_view/detection_frame.dart';
import 'package:omni_accelerant/src/camera_view/detection_overlay.dart';
import 'package:omni_accelerant/settings/webrtc_settings.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/developer_demos.dart';
import 'package:omni_accelerant/Pages/StreamPage/android_frame_detection.dart';
import 'package:omni_accelerant/src/rust/api/onnx.dart' show detectorLabels;
import 'package:omni_accelerant/src/rust/api/webcam.dart' show DetectionBox;
import 'package:omni_accelerant/Pages/StreamPage/gstreamer_pipeline.dart';
import 'package:permission_handler/permission_handler.dart';

// Stub on native, the WebRTC view on web.
import 'package:omni_accelerant/Pages/StreamPage/webrtc_view_stub.dart'
    if (dart.library.js_interop) 'package:omni_accelerant/Pages/StreamPage/webrtc_view.dart'
    as webrtc_import;
import 'package:omni_accelerant/Pages/StreamPage/browser_camera_section.dart';
import 'package:omni_accelerant/Pages/StreamPage/rust_webcam_view.dart';
import 'package:omni_accelerant/Pages/StreamPage/detection_status.dart';
import 'package:omni_accelerant/Pages/StreamPage/camera_peers.dart';
import 'package:omni_accelerant/Pages/StreamPage/dev_stats.dart';
import 'package:omni_accelerant/Pages/StreamPage/visit_questions.dart';
import 'package:omni_accelerant/Pages/StreamPage/visit_stats.dart';
import 'package:omni_accelerant/Pages/StreamPage/observant_api.dart';
// Nothing on native; on web the explicit ObservANT address, or the ObservANT that serves the page.
import 'package:omni_accelerant/Pages/StreamPage/observant_api_stub.dart'
    if (dart.library.js_interop) 'package:omni_accelerant/Pages/StreamPage/observant_api_web.dart';

final ObservantApi _observant = createObservantApi();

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

  bool _isPlaying = false;

  /// Android's detector on the plugin's frames (TP-W5.3); it runs while the picture plays.
  final AndroidFrameDetection _detection = AndroidFrameDetection();

  /// Class names for the boxes, read once from the Rust core when the first box is drawn.
  late final List<String> _labels = detectorLabels();

  /// The pipeline that last played and its source: Stop releases the plugin's pipeline, so Play has to set it again.
  String? _lastPipeline;
  String? _lastSource;
  bool _stopped = false;
  String? _errorMessage;
  _StartProblem? _startProblem;
  String _textureFailure = '';
  late final String _defaultNativeSource;

  // Android settings from webrtcSettings
  int get _androidWidth => widget.webrtcSettings.android.width;
  int get _androidHeight => widget.webrtcSettings.android.height;
  int get _androidFps => widget.webrtcSettings.android.fps;

  /// This platform's fallback chain — see [kSourceCandidates].
  List<String> get _sourceCandidates =>
      sourceCandidatesFor(defaultTargetPlatform);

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
    _defaultNativeSource = _pickDefaultSource();
    WidgetsBinding.instance.addObserver(this);
    textureId = _initNativeIfNeeded();
  }

  /// Back from the system settings, a start the permission stopped is tried again.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _startProblem != null) {
      _retryStart();
    }
  }

  void _retryStart() {
    setState(() {
      _startProblem = null;
      _errorMessage = null;
      textureId = _initNativeIfNeeded();
    });
  }

  String _pickDefaultSource() => _sourceCandidates.first;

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
          await _setPipeline(
            _pipelineBuilder.build(_defaultNativeSource),
            source: _defaultNativeSource,
          );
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

  Future<void> _setPipeline(String pipelineString, {String? source}) async {
    try {
      if (!mounted) return;
      setState(() {
        _errorMessage = null;
      });

      if (_isPlaying) {
        await NativeInferenceChannel.stop();
      }

      await NativeInferenceChannel.setPipeline(pipelineString);
      await NativeInferenceChannel.play();

      _lastPipeline = pipelineString;
      _lastSource = source;
      _stopped = false;
      if (!mounted) return;
      setState(() {
        _isPlaying = true;
      });
      unawaited(_detection.start());

      debugPrint('Pipeline set and playing: $pipelineString');
    } on PlatformException catch (e) {
      debugPrint('setPipeline failed: $e');
      final message = e.message ?? '';
      final bool missingElement =
          message.contains('no element') || message.contains('not found');
      // A missing element or failed state change falls back, from a source on the chain only: a button off it reports its own error.
      final bool shouldRetry =
          source != null &&
          _sourceCandidates.contains(source) &&
          (missingElement || e.code == 'command_failed');

      if (shouldRetry) {
        final String? diag = await NativeInferenceChannel.diagnose().catchError(
          (_) => null,
        );
        if (diag != null && diag.isNotEmpty) {
          debugPrint('GStreamer diagnose:\n$diag');
        }

        final String? nextSource = nextSourceAfter(source, _sourceCandidates);
        if (nextSource != null) {
          debugPrint(
            missingElement
                ? 'Pipeline "$source" missing an element; trying "$nextSource"'
                : 'Pipeline "$source" failed; trying "$nextSource"',
          );
          await _setPipeline(
            _pipelineBuilder.build(nextSource),
            source: nextSource,
          );
          return;
        }
      }

      if (!mounted) return;
      setState(() {
        // Name every source tried; `e.message` is only the last failure.
        _errorMessage = shouldRetry
            ? 'No video source worked (tried: ${_sourceCandidates.join(', ')}). '
                  'Last error: ${e.message}'
            : 'Pipeline error: ${e.message}';
        _isPlaying = false;
      });
    }
  }

  Future<void> _togglePlayPause() async {
    try {
      if (_isPlaying) {
        await NativeInferenceChannel.pause();
        _detection.stop();
        if (!mounted) return;
        setState(() {
          _isPlaying = false;
        });
      } else if (_stopped && _lastPipeline != null) {
        // After Stop the plugin has no pipeline: a bare play failed with "play failed" for good.
        await _setPipeline(_lastPipeline!, source: _lastSource);
      } else {
        await NativeInferenceChannel.play();
        if (!mounted) return;
        unawaited(_detection.start());
        setState(() {
          _isPlaying = true;
        });
      }
    } on PlatformException catch (e) {
      debugPrint('togglePlayPause failed: $e');
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Play/Pause error: ${e.message}';
      });
    }
  }

  Future<void> _stopPipeline() async {
    try {
      await NativeInferenceChannel.stop();
      _detection.stop();
      _stopped = true;
      if (!mounted) return;
      setState(() {
        _isPlaying = false;
      });
    } on PlatformException catch (e) {
      debugPrint('stop failed: $e');
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _detection.dispose();
    if (_usePluginPipeline) {
      NativeInferenceChannel.stop().catchError(
        (e) => debugPrint('stop on dispose failed: $e'),
      );
    }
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
              DetectionStatusLine(
                fetch: _observant.fetchHealthz,
                fallbackName: 'ObservANT',
                saveSettings: _observant.saveObservantSettings,
                observantUrl: observantUrl,
              ),
              VisitStatsPanel(fetch: _observant.fetchVisits),
              VisitQuestionsPanel(
                fetchHealth: _observant.fetchHealthz,
                post: _observant.postToObservant,
                stream: _observant.streamFromObservant,
              ),
              DevStatsPanel(
                fetch: _observant.fetchHealthz,
                playback: webrtc_import.playbackStatsSource,
              ),
              const SizedBox(height: 20),
              CameraPeers(
                fetchOwn: _observant.fetchHealthz,
                fetchFrom: _observant.fetchFrom,
              ),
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
              if (_errorMessage != null) _buildErrorMessage(_errorMessage!),
              _buildTextureWidget(),
              _buildPlaybackStatus(),
              _buildDetectionStatus(),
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
              : DetectionOverlay(frame: _overlayFrame(live)),
        ),
      ),
    ],
  );

  /// The last frame's boxes in the shared camera view's overlay, labelled by the detector's class list.
  OverlayFrame _overlayFrame(FrameDetections live) => OverlayFrame(
    source: Size(live.width.toDouble(), live.height.toDouble()),
    boxes: <OverlayBox>[
      for (final DetectionBox box in live.boxes)
        OverlayBox(
          rect: Rect.fromLTRB(box.x1, box.y1, box.x2, box.y2),
          classId: box.classId.toInt(),
          label: box.classId.toInt() < _labels.length
              ? _labels[box.classId.toInt()]
              : '${box.classId}',
          score: box.score,
        ),
    ],
  );

  /// The engine that detects, as the desktop chips name it, or why nothing does.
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
      return Text(
        l10n.streamDetectionEngine(live.engine, live.boxes.length),
        key: const Key('frame-detection'),
      );
    },
  );

  Widget _buildPlaybackStatus() {
    return Text(
      _isPlaying ? 'Playing' : 'Paused',
      style: TextStyle(
        fontWeight: FontWeight.bold,
        color: statusColors(
          context,
          _isPlaying ? StatusTone.success : StatusTone.warning,
        ).foreground,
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
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 10,
      children: [
        ElevatedButton.icon(
          icon: Icon(_isPlaying ? Icons.pause : Icons.play_arrow),
          label: Text(_isPlaying ? 'Pause' : 'Play'),
          onPressed: _togglePlayPause,
        ),
        ElevatedButton.icon(
          icon: const Icon(Icons.stop),
          label: Text(AppLocalizations.of(context)!.stopButton),
          onPressed: _stopPipeline,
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
      onPressed: () =>
          _setPipeline(_pipelineBuilder.build(source), source: source),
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
            ElevatedButton(
              onPressed: _retryStart,
              child: Text(AppLocalizations.of(context)!.retryButton),
            ),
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
