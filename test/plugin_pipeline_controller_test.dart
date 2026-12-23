// Android's pipeline controller against a plugin whose answers the test gives, in the order it chooses.
import 'dart:async';

import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_test/flutter_test.dart';
import 'package:omni_accelerant/Pages/StreamPage/plugin_pipeline_controller.dart';

/// Records every call and answers it as [answer] says; by default at once.
class _Plugin implements PluginPipelineCommands {
  final List<String> calls = <String>[];
  Future<void> Function(String call) answer = (_) async {};

  /// Why no more pictures come; null while they do.
  Future<String?> Function() pictures = () async => null;

  Future<void> _call(String call) {
    calls.add(call);
    return answer(call);
  }

  @override
  Future<void> setPipeline(String launchLine) => _call('set $launchLine');
  @override
  Future<void> play() => _call('play');
  @override
  Future<void> pause() => _call('pause');
  @override
  Future<void> stop() => _call('stop');
  @override
  Future<String?> failure(Duration silence) {
    calls.add('check ${silence.inSeconds} s');
    return pictures();
  }

  @override
  Future<String?> diagnose() async {
    await _call('diagnose');
    return 'plugins: none';
  }
}

PlatformException _failed(String message) =>
    PlatformException(code: 'command_failed', message: message);

void main() {
  late _Plugin plugin;
  late PluginPipelineController pipeline;
  late List<PluginPipelinePhase> phases;

  setUp(() {
    plugin = _Plugin();
    phases = <PluginPipelinePhase>[];
    pipeline = PluginPipelineController(
      sources: <String>['camera', 'auto', 'test'],
      launchLine: (String source) => source,
      commands: plugin,
    );
    pipeline.addListener(() => phases.add(pipeline.phase));
  });

  /// Lets every answer given so far reach the controller.
  Future<void> settle() => Future<void>.delayed(Duration.zero);

  test('a source that fails hands over to the next one of the chain', () async {
    plugin.answer = (String call) async {
      if (call == 'set camera') throw _failed('no camera');
    };
    await pipeline.start('camera');
    expect(plugin.calls, <String>[
      'set camera',
      'diagnose',
      'set auto',
      'play',
    ]);
    expect(phases, <PluginPipelinePhase>[
      PluginPipelinePhase.starting,
      PluginPipelinePhase.playing,
    ]);
    expect(pipeline.problem, isNull);

    // Stop released the pipeline: play starts what played last, without the source that failed.
    await pipeline.stop();
    expect(pipeline.phase, PluginPipelinePhase.idle);
    plugin.calls.clear();
    await pipeline.toggle();
    expect(plugin.calls, <String>['set auto', 'play']);
    expect(pipeline.phase, PluginPipelinePhase.playing);
  });

  test(
    'when no source plays, it keeps the last reason and can start again',
    () async {
      plugin.answer = (String call) async {
        if (call != 'diagnose') throw _failed('no $call');
      };
      await pipeline.start('camera');
      expect(pipeline.phase, PluginPipelinePhase.failed);
      expect(pipeline.problem, (
        fault: PluginPipelineFault.noSource,
        detail: 'no set test',
      ));

      plugin
        ..answer = ((_) async {})
        ..calls.clear();
      await pipeline.toggle();
      expect(plugin.calls, <String>['stop', 'set camera', 'play']);
      expect(pipeline.problem, isNull);
    },
  );

  test('a source outside the chain reports its own failure', () async {
    plugin.answer = (_) async => throw _failed('no such element');
    await pipeline.start('other');
    expect(plugin.calls, <String>['set other']);
    expect(pipeline.problem, (
      fault: PluginPipelineFault.source,
      detail: 'no such element',
    ));
  });

  test(
    'the second of two presses wins, and the first starts nothing more',
    () async {
      final Completer<void> camera = Completer<void>();
      plugin.answer = (String call) =>
          call == 'set camera' ? camera.future : Future<void>.value();
      final Future<void> first = pipeline.start('camera');
      final Future<void> second = pipeline.start('test');
      camera.complete();
      await Future.wait(<Future<void>>[first, second]);
      expect(plugin.calls, <String>['set camera', 'stop', 'set test', 'play']);
      expect(pipeline.phase, PluginPipelinePhase.playing);
    },
  );

  test(
    'the first press fails late: no fallback overrides the second',
    () async {
      final Completer<void> camera = Completer<void>();
      plugin.answer = (String call) =>
          call == 'set camera' ? camera.future : Future<void>.value();
      final Future<void> first = pipeline.start('camera');
      await pipeline.start('test');
      camera.completeError(_failed('no camera'));
      await first;
      expect(plugin.calls, <String>['set camera', 'stop', 'set test', 'play']);
      expect(pipeline.phase, PluginPipelinePhase.playing);
      expect(pipeline.problem, isNull);
    },
  );

  test('a stop during a start ends it, whatever the start answers', () async {
    final Completer<void> camera = Completer<void>();
    plugin.answer = (String call) =>
        call == 'set camera' ? camera.future : Future<void>.value();
    final Future<void> start = pipeline.start('camera');
    await pipeline.toggle();
    expect(plugin.calls, <String>[
      'set camera',
    ], reason: 'nothing to pause yet');
    await pipeline.stop();
    camera.complete();
    await start;
    await settle();
    expect(plugin.calls, <String>['set camera', 'stop']);
    expect(pipeline.phase, PluginPipelinePhase.idle);
  });

  test('a stop refused during a start leaves no endless "starting"', () async {
    final Completer<void> camera = Completer<void>();
    plugin.answer = (String call) => switch (call) {
      'set camera' => camera.future,
      _ => Future<void>.error(_failed('$call refused')),
    };
    final Future<void> start = pipeline.start('camera');
    await pipeline.stop();
    camera.complete();
    await start;
    expect(pipeline.phase, PluginPipelinePhase.failed);
    expect(pipeline.problem, (
      fault: PluginPipelineFault.command,
      detail: 'stop refused',
    ));
  });

  test('a refused pause or play is told and changes nothing', () async {
    await pipeline.start('camera');
    plugin.answer = (String call) async => throw _failed('$call refused');
    await pipeline.toggle();
    expect(pipeline.phase, PluginPipelinePhase.playing);
    expect(pipeline.problem?.detail, 'pause refused');

    plugin.answer = (_) async {};
    await pipeline.toggle();
    expect(pipeline.phase, PluginPipelinePhase.paused);
    expect(pipeline.problem, isNull);

    plugin.answer = (String call) async => throw _failed('$call refused');
    await pipeline.toggle();
    expect(pipeline.phase, PluginPipelinePhase.paused);
    expect(pipeline.problem?.detail, 'play refused');
  });

  test('a page that goes stops the pipeline and hears nothing more', () async {
    final Completer<void> camera = Completer<void>();
    plugin.answer = (String call) => switch (call) {
      'set camera' => camera.future,
      'stop' => Future<void>.error(_failed('already gone')),
      _ => Future<void>.value(),
    };
    final Future<void> start = pipeline.start('camera');
    phases.clear();
    pipeline.dispose();
    camera.complete();
    await start;
    await settle();
    expect(plugin.calls, <String>['set camera', 'stop']);
    expect(phases, isEmpty);
  });

  testWidgets('a picture that stops ends "playing", and a retry plays again', (
    WidgetTester tester,
  ) async {
    await pipeline.start('camera');
    plugin.calls.clear();
    await tester.pump(PluginPipelineController.checkEvery);
    expect(plugin.calls, <String>['check 5 s']);
    expect(pipeline.phase, PluginPipelinePhase.playing);

    plugin.pictures = () async => 'no frame for 5012 ms';
    await tester.pump(PluginPipelineController.checkEvery);
    expect(pipeline.phase, PluginPipelinePhase.failed);
    expect(pipeline.problem, (
      fault: PluginPipelineFault.died,
      detail: 'no frame for 5012 ms',
    ));
    expect(plugin.calls, <String>['check 5 s', 'check 5 s', 'stop']);

    plugin
      ..pictures = (() async => null)
      ..calls.clear();
    await tester.pump(PluginPipelineController.checkEvery * 2);
    expect(plugin.calls, isEmpty, reason: 'only what plays is checked');
    await pipeline.start();
    expect(plugin.calls, <String>['stop', 'set camera', 'play']);
    expect(pipeline.phase, PluginPipelinePhase.playing);
    expect(pipeline.problem, isNull);
    pipeline.dispose();
  });

  testWidgets('a plugin that lost its pipeline does not play either', (
    WidgetTester tester,
  ) async {
    await pipeline.start('camera');
    plugin.pictures = () async => throw _failed('no controller');
    await tester.pump(PluginPipelineController.checkEvery);
    expect(pipeline.problem, (
      fault: PluginPipelineFault.died,
      detail: 'no controller',
    ));
    pipeline.dispose();
  });

  testWidgets('a check answered after a stop changes nothing', (
    WidgetTester tester,
  ) async {
    final Completer<String?> check = Completer<String?>();
    plugin.pictures = () => check.future;
    await pipeline.start('camera');
    await tester.pump(PluginPipelineController.checkEvery);
    await pipeline.stop();
    check.complete('the source ended');
    await tester.pump();
    expect(pipeline.phase, PluginPipelinePhase.idle);
    expect(pipeline.problem, isNull);
    pipeline.dispose();
  });

  testWidgets('a check sent during a stop does not make it a failure', (
    WidgetTester tester,
  ) async {
    await pipeline.start('camera');
    final Completer<void> stopped = Completer<void>();
    final Completer<String?> check = Completer<String?>();
    plugin
      ..answer = ((_) => stopped.future)
      ..pictures = () => check.future;
    final Future<void> stop = pipeline.stop();
    await tester.pump(PluginPipelineController.checkEvery);
    expect(plugin.calls.last, 'check 5 s');
    // The plugin answers in the order it was asked.
    stopped.complete();
    await stop;
    check.complete('no pipeline');
    await tester.pump();
    expect(pipeline.phase, PluginPipelinePhase.idle);
    expect(pipeline.problem, isNull);
    pipeline.dispose();
  });

  test('in the background the camera is free, and the return plays', () async {
    await pipeline.start('test');
    plugin.calls.clear();
    pipeline
      ..background()
      ..background();
    await settle();
    expect(plugin.calls, <String>['stop']);
    await pipeline.start('camera');
    expect(plugin.calls, <String>[
      'stop',
    ], reason: 'no start before the return');

    pipeline.foreground();
    await settle();
    expect(plugin.calls, <String>['stop', 'set camera', 'play']);
    expect(pipeline.phase, PluginPipelinePhase.playing);
  });

  Future<void> leaveAndReturn() async {
    pipeline.background();
    await settle();
    pipeline.foreground();
    await settle();
  }

  test(
    'a camera that does not open again is told, and the next return finds it',
    () async {
      await pipeline.start('camera');
      plugin
        ..answer = ((String call) async {
          if (call == 'set camera') throw _failed('camera in use');
        })
        ..calls.clear();
      await leaveAndReturn();
      expect(plugin.calls, <String>[
        'stop',
        'set camera',
      ], reason: 'no test picture');
      expect(pipeline.phase, PluginPipelinePhase.failed);
      expect(pipeline.problem, (
        fault: PluginPipelineFault.source,
        detail: 'camera in use',
      ));

      plugin
        ..answer = ((_) async {})
        ..calls.clear();
      await leaveAndReturn();
      expect(plugin.calls, <String>['stop', 'set camera', 'play']);
      expect(pipeline.phase, PluginPipelinePhase.playing);
    },
  );

  test(
    'a camera that another app held at first is tried on the return',
    () async {
      plugin.answer = (String call) async {
        if (call == 'set camera') throw _failed('camera in use');
      };
      await pipeline.start('camera');
      expect(plugin.calls.last, 'play', reason: 'the next of the chain plays');
      plugin
        ..answer = ((_) async {})
        ..calls.clear();
      await leaveAndReturn();
      expect(plugin.calls, <String>['stop', 'set camera', 'play']);
    },
  );

  test('a stop or a pause under way holds on the return', () async {
    for (final Future<void> Function() press in <Future<void> Function()>[
      pipeline.stop,
      pipeline.toggle,
    ]) {
      plugin.answer = (_) async {};
      await pipeline.start('camera');
      final Completer<void> slow = Completer<void>();
      plugin
        ..answer = ((_) => slow.future)
        ..calls.clear();
      final Future<void> pressed = press();
      pipeline.background();
      slow.complete();
      await pressed;
      await settle();
      pipeline.foreground();
      await settle();
      expect(plugin.calls, isNot(contains('set camera')));
      expect(pipeline.phase, PluginPipelinePhase.idle);
    }
  });

  test('what a user paused or stopped stays so on the return', () async {
    await pipeline.start('camera');
    await pipeline.toggle();
    expect(pipeline.phase, PluginPipelinePhase.paused);
    for (int visit = 0; visit < 2; visit++) {
      pipeline.background();
      await settle();
      pipeline.foreground();
      await settle();
      expect(pipeline.phase, PluginPipelinePhase.idle);
    }
    expect(plugin.calls, <String>['set camera', 'play', 'pause', 'stop']);
  });

  test(
    'a page that goes before any start, or after a stop, sends nothing',
    () async {
      pipeline.dispose();
      await settle();
      expect(plugin.calls, isEmpty);

      final PluginPipelineController stopped = PluginPipelineController(
        sources: <String>['camera'],
        launchLine: (String source) => source,
        commands: plugin,
      );
      await stopped.start();
      await stopped.stop();
      plugin.calls.clear();
      stopped.dispose();
      await settle();
      expect(plugin.calls, isEmpty);
    },
  );
}
