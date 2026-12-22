/// Android's camera pipeline: which source the plugin plays, the fallback between them, and what went wrong.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:kataglyphis_native_inference/kataglyphis_native_inference.dart';
import 'package:omni_accelerant/Pages/StreamPage/gstreamer_pipeline.dart';

enum PluginPipelinePhase {
  /// The plugin holds no pipeline: before the first start, and after a stop.
  idle,

  /// A source is being set up; a slow device gets 15 s for each one that is tried.
  starting,
  playing,
  paused,

  /// No source plays, and [PluginPipelineController.problem] says why.
  failed,
}

enum PluginPipelineFault {
  /// Every source of the chain failed; the detail is the last one's.
  noSource,

  /// The chosen source failed, and no other stands in for it.
  source,

  /// The plugin refused a pause, a play or a stop.
  command,

  /// The source played and then gave no more pictures.
  died,
}

typedef PluginPipelineProblem = ({PluginPipelineFault fault, String detail});

/// The channel calls the controller makes; a test passes its own.
class PluginPipelineCommands {
  const PluginPipelineCommands();

  Future<void> setPipeline(String launchLine) =>
      NativeInferenceChannel.setPipeline(launchLine);
  Future<void> play() => NativeInferenceChannel.play();
  Future<void> pause() => NativeInferenceChannel.pause();
  Future<void> stop() => NativeInferenceChannel.stop();
  Future<String?> diagnose() => NativeInferenceChannel.diagnose();
  Future<String?> failure(Duration silence) =>
      NativeInferenceChannel.pipelineFailure(silence);
}

/// Starts, pauses, stops and watches the plugin's pipeline. The newest request wins: what an older one still answers is dropped.
class PluginPipelineController extends ChangeNotifier {
  PluginPipelineController({
    required this.sources,
    required this._launchLine,
    this._commands = const PluginPipelineCommands(),
  });

  /// How often a playing pipeline is asked whether pictures still come.
  static const Duration checkEvery = Duration(seconds: 2);

  /// Android's camera source tells nobody that another app took the camera: only this long without a picture shows it.
  static const Duration silence = Duration(seconds: 5);

  /// The fallback chain, best first; a source outside it reports its own failure.
  final List<String> sources;
  final String Function(String source) _launchLine;
  final PluginPipelineCommands _commands;

  PluginPipelinePhase _phase = PluginPipelinePhase.idle;
  PluginPipelineProblem? _problem;

  /// The source that played last; before the first one plays, the one asked for.
  String? _source;

  /// The source of the last choice, which a stand-in from the chain does not change.
  String? _chosen;

  /// What has played once: no test picture stands in for a camera that another app holds for a while.
  final Set<String> _played = <String>{};

  /// Whether the last press was to play. A failure does not change it, nor does the plugin's answer.
  bool _wanted = false;
  int _request = 0;
  Timer? _checks;

  /// In the background: whether the return starts a source; null while the app is on the screen.
  bool? _startOnReturn;

  PluginPipelinePhase get phase => _phase;
  PluginPipelineProblem? get problem => _problem;

  /// Plays [source], or the first after it on the chain that works; without one, what played last.
  Future<void> start([String? source]) async {
    final String first = source ?? _source ?? sources.first;
    _source = first;
    _chosen = source ?? _chosen ?? first;
    _wanted = true;
    // Such as a texture that only now is ready: Android gives an app in the background no camera.
    if (_startOnReturn != null) {
      _startOnReturn = true;
      return;
    }
    final int request = ++_request;
    final bool holdsPipeline = _phase != PluginPipelinePhase.idle;
    _become(PluginPipelinePhase.starting);
    if (holdsPipeline) await _stopQuietly();
    if (request == _request) await _startFrom(first, request);
  }

  /// Pauses what plays and plays what is paused; after a stop or a failure the plugin has nothing, so it starts again.
  Future<void> toggle() => switch (_phase) {
    PluginPipelinePhase.playing => _command(
      _commands.pause,
      PluginPipelinePhase.paused,
    ),
    PluginPipelinePhase.paused => _command(
      _commands.play,
      PluginPipelinePhase.playing,
    ),
    PluginPipelinePhase.idle || PluginPipelinePhase.failed => start(),
    PluginPipelinePhase.starting => Future<void>.value(),
  };

  Future<void> stop() => _command(_commands.stop, PluginPipelinePhase.idle);

  /// The app left the screen: other apps get the camera, and [foreground] starts again what was to play.
  void background() {
    if (_startOnReturn != null) return;
    _startOnReturn = _wanted;
    if (_phase != PluginPipelinePhase.idle) unawaited(stop());
  }

  void foreground() {
    final bool wanted = _startOnReturn ?? false;
    _startOnReturn = null;
    if (wanted) unawaited(start(_chosen));
  }

  @override
  void dispose() {
    _checks?.cancel();
    _request++;
    // Idle, the plugin holds nothing; a platform without the plugin never leaves it, and would only answer an error.
    if (_phase != PluginPipelinePhase.idle) unawaited(_stopQuietly());
    super.dispose();
  }

  Future<void> _startFrom(String source, int request) async {
    final PlatformException? failure = await _play(source, request);
    if (request != _request) return;
    if (failure == null) {
      _source = source;
      _played.add(source);
      debugPrint('Pipeline playing: ${_launchLine(source)}');
      _become(PluginPipelinePhase.playing);
      return;
    }
    debugPrint('Pipeline "$source" failed: $failure');
    final bool fallsBack = _fallsBack(source, failure);
    if (fallsBack) await _logDiagnosis();
    if (request != _request) return;
    final String? next = fallsBack ? nextSourceAfter(source, sources) : null;
    if (next != null) {
      debugPrint('Trying "$next" instead');
      await _startFrom(next, request);
      return;
    }
    _become(PluginPipelinePhase.failed, (
      fault: fallsBack
          ? PluginPipelineFault.noSource
          : PluginPipelineFault.source,
      detail: _detail(failure),
    ));
  }

  /// Null when [source] plays; a request that is no longer the newest sends no play.
  Future<PlatformException?> _play(String source, int request) async {
    try {
      await _commands.setPipeline(_launchLine(source));
      if (request == _request) await _commands.play();
      return null;
    } on PlatformException catch (error) {
      return error;
    }
  }

  /// A missing element or a failed state change is worth another source, but only for one on the chain that never played.
  bool _fallsBack(String source, PlatformException failure) {
    final String message = failure.message ?? '';
    return sources.contains(source) &&
        !_played.contains(source) &&
        (failure.code == 'command_failed' ||
            message.contains('no element') ||
            message.contains('not found'));
  }

  Future<void> _command(
    Future<void> Function() send,
    PluginPipelinePhase then,
  ) async {
    final int request = ++_request;
    _wanted = then == PluginPipelinePhase.playing;
    try {
      await send();
      if (request == _request) _become(then);
    } on PlatformException catch (error) {
      debugPrint('The plugin refused: $error');
      if (request != _request) return;
      // The start this request ended reports nothing any more, so nobody else would leave its phase.
      _become(
        _phase == PluginPipelinePhase.starting
            ? PluginPipelinePhase.failed
            : _phase,
        (fault: PluginPipelineFault.command, detail: _detail(error)),
      );
    }
  }

  Future<void> _check() async {
    final int request = _request;
    String? reason;
    try {
      reason = await _commands.failure(silence);
    } on PlatformException catch (error) {
      reason = _detail(error);
    }
    if (reason == null || request != _request) return;
    // Sent while a stop or a pause was under way, and answered after it.
    if (_phase != PluginPipelinePhase.playing) return;
    debugPrint('The pipeline gives no more pictures: $reason');
    _request++;
    _become(PluginPipelinePhase.failed, (
      fault: PluginPipelineFault.died,
      detail: reason,
    ));
    await _stopQuietly();
  }

  Future<void> _stopQuietly() async {
    try {
      await _commands.stop();
    } on PlatformException catch (error) {
      debugPrint('stop failed: $error');
    }
  }

  Future<void> _logDiagnosis() async {
    try {
      debugPrint('GStreamer diagnose:\n${await _commands.diagnose()}');
    } on PlatformException catch (error) {
      debugPrint('diagnose failed: $error');
    }
  }

  void _become(PluginPipelinePhase phase, [PluginPipelineProblem? problem]) {
    _phase = phase;
    _problem = problem;
    _checks?.cancel();
    _checks = phase == PluginPipelinePhase.playing
        ? Timer.periodic(checkEvery, (_) => unawaited(_check()))
        : null;
    notifyListeners();
  }

  static String _detail(PlatformException error) => error.message ?? error.code;
}
