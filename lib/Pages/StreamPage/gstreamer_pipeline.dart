/// The plugin's GStreamer pipelines on Android, per source, and the order the Stream page tries sources in.
library;

import 'package:flutter/foundation.dart';

/// Default framerate where the settings name none (frames per second).
const int kDefaultFramerate = 30;

// Pipeline Builder

/// Builds the Android plugin's GStreamer pipeline strings per video source.
class GStreamerPipelineBuilder {
  /// Creates a pipeline builder with the specified dimensions and framerate.
  const GStreamerPipelineBuilder({
    required this.width,
    required this.height,
    required this.fps,
  });

  /// Video width in pixels.
  final int width;

  /// Video height in pixels.
  final int height;

  /// Target framerate.
  final int fps;

  /// The plugin draws through the GL sink it names `overlay`.
  String get _sink =>
      'glimagesink name=overlay qos=true sync=false max-lateness=20000000';

  /// The detector's copy of the frame is at most this wide; its height keeps the aspect, rounded to even.
  static const int detectWidth = 320;

  int get _detectWidth => width < detectWidth ? width : detectWidth;
  int get _detectHeight => ((height * _detectWidth / width) / 2).round() * 2;

  /// Android camera frames as RGBA in system memory; forces no AHardwareBuffer/NV12, since devices negotiate different
  /// memory types.
  String get _androidCameraRgba =>
      'video/x-raw,width=$width,height=$height,framerate=$fps/1 '
      '! videoconvert ! video/x-raw,format=RGBA,width=$width,height=$height';

  /// Android videotestsrc frames, RGBA straight from the source: its system-memory frames break preroll under the
  /// camera chain's caps.
  String get _androidTestRgba =>
      'video/x-raw,format=RGBA,width=$width,height=$height,framerate=$fps/1';

  /// The tee after the RGBA frames: one branch to the GL sink, one scaled into `appsink name=frames`, which the plugin's
  /// `latestFrame` pulls for the detector (TP-W5.3). The leaky queue and the sink keep one frame, so it never holds
  /// up the picture, and `async=false` keeps it out of preroll.
  String get _teeToSinkAndDetector =>
      'tee name=t '
      't. ! queue ! glupload ! glcolorconvert ! $_sink '
      't. ! queue leaky=downstream max-size-buffers=1 ! videoscale '
      '! video/x-raw,width=$_detectWidth,height=$_detectHeight '
      '! appsink name=frames max-buffers=1 drop=true sync=false async=false';

  /// The pipeline string for [source]; an unknown source gets the ball test pattern.
  String build(String source) {
    return switch (source) {
      'videotestsrc' => _buildTestPattern('ball'),
      'ahcsrc' => _buildAndroidCamera('ahcsrc'),
      'ahc2src' => _buildAndroidCamera('ahc2src'),
      'autovideosrc' => _buildAndroidCamera('autovideosrc'),
      _ => _buildTestPattern('ball'),
    };
  }

  String _buildTestPattern(String pattern) =>
      'videotestsrc pattern=$pattern ! $_androidTestRgba ! $_teeToSinkAndDetector';

  String _buildAndroidCamera(String source) =>
      '$source ! $_androidCameraRgba ! $_teeToSinkAndDetector';
}

// Source fallback policy

/// Video sources per platform, best first; each ends in hardware-free `videotestsrc` rather than a dead texture.
const Map<TargetPlatform, List<String>> kSourceCandidates =
    <TargetPlatform, List<String>>{
      TargetPlatform.android: <String>[
        'ahcsrc',
        'autovideosrc',
        'videotestsrc',
      ],
    };

/// The fallback chain for [platform], or a hardware-free default.
List<String> sourceCandidatesFor(TargetPlatform platform) =>
    kSourceCandidates[platform] ?? const <String>['videotestsrc'];

/// The source after [failed]; `null` when exhausted or off-chain, so a hand-picked pipeline keeps its own error.
String? nextSourceAfter(String failed, List<String> candidates) {
  final int index = candidates.indexOf(failed);
  if (index == -1 || index + 1 >= candidates.length) return null;
  return candidates[index + 1];
}
