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
}

/// Starts, pauses and stops the plugin's pipeline. The newest request wins: what an older one still answers is dropped.
class PluginPipelineController extends ChangeNotifier {
  PluginPipelineController({
    required this.sources,
    required this._launchLine,
    this._commands = const PluginPipelineCommands(),
  });

  /// The fallback chain, best first; a source outside it reports its own failure.
  final List<String> sources;
  final String Function(String source) _launchLine;
  final PluginPipelineCommands _commands;

  PluginPipelinePhase _phase = PluginPipelinePhase.idle;
  PluginPipelineProblem? _problem;

  /// The source that played last; before the first one plays, the one asked for.
  String? _source;
  int _request = 0;

  PluginPipelinePhase get phase => _phase;
  PluginPipelineProblem? get problem => _problem;

  /// Plays [source], or the first after it on the chain that works; without one, what played last.
  Future<void> start([String? source]) async {
    final int request = ++_request;
    final bool holdsPipeline = _phase != PluginPipelinePhase.idle;
    final String first = source ?? _source ?? sources.first;
    _source = first;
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

  @override
  void dispose() {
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

  /// A missing element or a failed state change is worth another source, but only for a source on the chain.
  bool _fallsBack(String source, PlatformException failure) {
    final String message = failure.message ?? '';
    return sources.contains(source) &&
        (failure.code == 'command_failed' ||
            message.contains('no element') ||
            message.contains('not found'));
  }

  Future<void> _command(
    Future<void> Function() send,
    PluginPipelinePhase then,
  ) async {
    final int request = ++_request;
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
    notifyListeners();
  }

  static String _detail(PlatformException error) => error.message ?? error.code;
}
