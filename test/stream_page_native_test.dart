// On Android the Stream page drives the plugin over a MethodChannel; only a device ran these calls and their source fallback before.
@TestOn('vm')
library;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:permission_handler/permission_handler.dart';

import 'package:anthology/Testing/real_fonts.dart';
import 'package:omni_accelerant/Pages/StreamPage/plugin_pipeline_controller.dart';
import 'package:omni_accelerant/Pages/StreamPage/webcam_control.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/camera_view/detection_controls.dart';
import 'package:omni_accelerant/src/camera_view/detection_overlay.dart';
import 'package:omni_accelerant/src/camera_view/detection_stats.dart';
import 'package:omni_accelerant/src/developer_demos.dart';
import 'package:omni_accelerant/src/inference/execution_providers.dart';
import 'package:omni_accelerant/src/rust/api/onnx.dart';
import 'package:omni_accelerant/src/rust/api/webcam.dart';
import 'package:omni_accelerant/src/rust/frb_generated.dart';

import 'support/fake_detector_labels.dart';
import 'support/stream_page_app.dart';

/// Stands in for the plugin: records every call, fails `setPipeline` for each source in [missing], and refuses every method in [refused].
class _FakePlugin {
  _FakePlugin({
    this.missing = const <String>{},
    this.createFails = false,
    this.refused = const <String>{},
    this.commandFailures = const <String, (String, String)>{},
    this.detector,
  });

  /// The APK's detector; null ships none. With one, every `latestFrame` is a 4x2 picture.
  final String? detector;

  final Set<String> missing;
  final bool createFails;
  final Set<String> refused;

  /// Per source, the method that fails and its text, answered as the real plugin's runCommand does: `command_failed`.
  final Map<String, (String, String)> commandFailures;
  final List<MethodCall> calls = <MethodCall>[];
  String? _source;

  /// Why no more pictures come; null while they do. Its checks are not in [calls]: they follow the clock.
  String? silence;

  List<String> get methods => <String>[
    for (final MethodCall c in calls) c.method,
  ];

  List<String> get pipelines => <String>[
    for (final MethodCall c in calls)
      if (c.method == 'setPipeline') c.arguments as String,
  ];

  /// TP-W5.3's detection methods, apart from [calls]: they follow every play and would crowd the pipeline sequences.
  final List<String> detectionCalls = <String>[];

  Future<Object?> handle(MethodCall call) async {
    if (call.method == 'detectorModel' || call.method == 'latestFrame') {
      detectionCalls.add(call.method);
      if (detector == null || call.method == 'detectorModel') return detector;
      return <String, Object>{
        'width': 4,
        'height': 2,
        'rgba': Uint8List(4 * 2 * 4),
      };
    }
    if (call.method == 'pipelineFailure') return silence;
    calls.add(call);
    if (refused.contains(call.method)) {
      throw PlatformException(
        code: 'refused',
        message: '${call.method} refused',
      );
    }
    if (call.method == 'setPipeline') {
      _source = (call.arguments as String).split(' ').first;
    }
    final (String, String)? failure = commandFailures[_source];
    if (failure != null && failure.$1 == call.method) {
      throw PlatformException(code: 'command_failed', message: failure.$2);
    }
    switch (call.method) {
      case 'create':
        if (createFails) {
          throw PlatformException(code: 'texture', message: 'no registrar');
        }
        return 7;
      case 'setPipeline':
        final String source = (call.arguments as String).split(' ').first;
        if (missing.contains(source)) {
          throw PlatformException(
            code: 'pipeline_error',
            message: 'no element "$source"',
          );
        }
        return null;
      case 'diagnose':
        return 'fake diagnosis';
      default:
        return null;
    }
  }
}

/// The Rust core's detector: a person and a cat in every frame.
class _FakeCore extends FakeDetectorLabelsApi {
  /// The device of each frame, as the page named it.
  final List<String> devices = <String>[];

  @override
  double crateApiWebcamDefaultScoreThreshold() => 0.4;

  @override
  void crateApiOnnxUseAppModel({required String path}) {}

  @override
  Future<ImageDetectionRun> crateApiOnnxDetectFrame({
    required String device,
    required List<int> rgba,
    required int width,
    required int height,
    required int frame,
  }) async {
    devices.add(device);
    return ImageDetectionRun(
      boxes: <DetectionBox>[
        for (final (int id, double score) in <(int, double)>[
          (0, 0.9),
          (15, 0.6),
        ])
          DetectionBox(
            x1: 0,
            y1: 0,
            x2: 2,
            y2: 2,
            score: score,
            classId: PlatformInt64Util.from(id),
          ),
      ],
      backend: 'ort',
      executionProvider: 'xnnpack',
      model: 'detector.onnx',
    );
  }
}

/// Answers permission_handler's channel as Android would: the camera's status is [status].
class _FakePermissions {
  _FakePermissions(this.status);

  /// The answer to the next request; a test changes it, as a user who grants the camera later does.
  PermissionStatus status;
  bool settingsOpened = false;
  int requests = 0;

  Future<Object?> handle(MethodCall call) async {
    switch (call.method) {
      case 'requestPermissions':
        requests++;
        return <int, int>{
          for (final Object? p in call.arguments as List<Object?>)
            p! as int: status.index,
        };
      case 'openAppSettings':
        settingsOpened = true;
        return true;
      default:
        return status.index;
    }
  }
}

/// Frames for the channel answers a tap starts; not pumpAndSettle, which a spinning progress indicator never lets end.
Future<void> pumpAWhile(WidgetTester tester) async {
  for (int frame = 0; frame < 5; frame++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

const MethodChannel _permissionChannel = MethodChannel(
  'flutter.baseflow.com/permissions/methods',
);

/// The Retry and Open settings buttons' words in the app's current language, so the test follows the locale the app picks.
String _retry(WidgetTester tester) =>
    AppLocalizations.of(tester.element(find.byType(Scaffold).first))!
        .retryButton;

String _stop(WidgetTester tester) =>
    AppLocalizations.of(tester.element(find.byType(Scaffold).first))!
        .stopButton;

/// The line under the picture: the pipeline's phase in words.
String _status(WidgetTester tester) => tester
    .widget<Text>(find.byKey(const Key('playback-status'), skipOffstage: false))
    .data!;

String _stopped(WidgetTester tester) =>
    AppLocalizations.of(tester.element(find.byType(Scaffold).first))!
        .cameraStopped;

String _openSettings(WidgetTester tester) =>
    AppLocalizations.of(tester.element(find.byType(Scaffold).first))!
        .openSettingsButton;

void main() {
  // The app hides the developer demos by default; these tests drive them.
  developerDemos = true;
  setUpAll(loadAnthologyFonts);

  final TargetPlatformVariant android = TargetPlatformVariant.only(
    TargetPlatform.android,
  );

  /// Answers the camera permission as [status] for the rest of the test.
  Future<_FakePermissions> grant(
    WidgetTester tester, [
    PermissionStatus status = PermissionStatus.granted,
  ]) async {
    final _FakePermissions permissions = _FakePermissions(status);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      _permissionChannel,
      permissions.handle,
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        _permissionChannel,
        null,
      ),
    );
    return permissions;
  }

  /// The page on Android with the camera granted, playing through [plugin].
  Future<void> pumpGranted(WidgetTester tester, _FakePlugin plugin) async {
    await grant(tester);
    await pumpStreamPageApp(tester, plugin.handle);
  }

  testWidgets(
    'a camera the pipeline cannot open falls back to the next source',
    (WidgetTester tester) async {
      final _FakePlugin plugin = _FakePlugin(missing: <String>{'ahcsrc'});
      await pumpGranted(tester, plugin);

      expect(plugin.methods.take(5), <String>[
        'create',
        'setPipeline',
        'diagnose',
        'setPipeline',
        'play',
      ]);
      expect(plugin.pipelines.last, startsWith('autovideosrc'));
      expect(find.text('Playing'), findsOneWidget);
      expect(find.textContaining('No video source worked'), findsNothing);

      await unmountApp(tester);
    },
    variant: android,
  );

  testWidgets(
    'the plugin\'s command_failed falls back with the texts a device sends',
    (WidgetTester tester) async {
      // The exception's text and getLastError(), as the plugin joins them (both in gstreamer_native.cpp).
      final _FakePlugin plugin = _FakePlugin(
        commandFailures: <String, (String, String)>{
          'ahcsrc': (
            'setPipeline',
            'setPipeline failed\nMissing GStreamer element: ahcsrc',
          ),
          'autovideosrc': (
            'play',
            'play failed\nPipeline still ASYNC after 15s - caps negotiation '
                'failed or source unavailable',
          ),
        },
      );
      await pumpGranted(tester, plugin);

      expect(plugin.pipelines.map((String p) => p.split(' ').first), <String>[
        'ahcsrc',
        'autovideosrc',
        'videotestsrc',
      ]);
      expect(plugin.methods.last, 'play');
      expect(find.text('Playing'), findsOneWidget);
      expect(find.textContaining('No video source worked'), findsNothing);

      await unmountApp(tester);
    },
    variant: android,
  );

  testWidgets('with every source missing the error names all of them', (
    WidgetTester tester,
  ) async {
    final _FakePlugin plugin = _FakePlugin(
      missing: <String>{'ahcsrc', 'autovideosrc', 'videotestsrc'},
    );
    await pumpGranted(tester, plugin);

    expect(plugin.pipelines.map((String p) => p.split(' ').first), <String>[
      'ahcsrc',
      'autovideosrc',
      'videotestsrc',
    ]);
    expect(plugin.methods, isNot(contains('play')));
    expect(
      find.text(
        'No video source worked (tried: ahcsrc, autovideosrc, videotestsrc). '
        'Last error: no element "videotestsrc"',
      ),
      findsOneWidget,
    );

    await unmountApp(tester);
  }, variant: android);

  testWidgets('the play/pause button pauses and resumes the pipeline', (
    WidgetTester tester,
  ) async {
    final _FakePlugin plugin = _FakePlugin();
    await pumpGranted(tester, plugin);
    plugin.calls.clear();

    await tester.tap(find.text('Pause'));
    await tester.pump();
    expect(plugin.methods, <String>['pause']);
    expect(find.text('Paused'), findsOneWidget);

    await tester.tap(find.text('Play'));
    await tester.pump();
    expect(plugin.methods, <String>['pause', 'play']);
    expect(find.text('Playing'), findsOneWidget);

    await unmountApp(tester);
  }, variant: android);

  testWidgets(
    'playing asks the plugin for the APK detector, and without one the page says so',
    (WidgetTester tester) async {
      // TP-W5.3: the fake answers no detector, so no frame is pulled and the page names why.
      final _FakePlugin plugin = _FakePlugin();
      await pumpGranted(tester, plugin);
      await tester.pump();
      expect(plugin.detectionCalls, <String>['detectorModel']);
      final Text status = tester.widget<Text>(
        find.byKey(const Key('frame-detection'), skipOffstage: false),
      );
      // In either locale the line names the APK that ships no detector.
      expect(status.data, contains('APK'));

      await unmountApp(tester);
    },
    variant: android,
  );

  testWidgets('the stop button stops the pipeline', (
    WidgetTester tester,
  ) async {
    final _FakePlugin plugin = _FakePlugin();
    await pumpGranted(tester, plugin);
    plugin.calls.clear();

    await tester.tap(find.text(_stop(tester)));
    await tester.pump();
    expect(plugin.methods, <String>['stop']);
    expect(_status(tester), _stopped(tester));

    await unmountApp(tester);
  }, variant: android);

  testWidgets('play after stop sets the pipeline again, which stop released', (
    WidgetTester tester,
  ) async {
    final _FakePlugin plugin = _FakePlugin();
    await pumpGranted(tester, plugin);
    final String first = plugin.pipelines.single;
    plugin.calls.clear();

    await tester.tap(find.text(_stop(tester)));
    await tester.pump();
    await tester.tap(find.text('Play'));
    await tester.pump();
    // Android's plugin has no pipeline after stop, so a bare play there fails.
    expect(plugin.methods, <String>['stop', 'setPipeline', 'play']);
    expect(plugin.pipelines.single, first);
    expect(find.text('Playing'), findsOneWidget);

    // A pause keeps the pipeline: its play is the plain one.
    plugin.calls.clear();
    await tester.tap(find.text('Pause'));
    await tester.pump();
    await tester.tap(find.text('Play'));
    await tester.pump();
    expect(plugin.methods, <String>['pause', 'play']);

    await unmountApp(tester);
  }, variant: android);

  testWidgets('a stop the plugin refuses does not claim the stream stopped', (
    WidgetTester tester,
  ) async {
    final _FakePlugin plugin = _FakePlugin(refused: <String>{'stop'});
    await pumpGranted(tester, plugin);

    await tester.tap(find.text(_stop(tester)));
    await tester.pump();
    expect(find.text('Playing'), findsOneWidget);

    await unmountApp(tester);
  }, variant: android);

  testWidgets(
    'a source button stops the running pipeline and plays the chosen one',
    (WidgetTester tester) async {
      final _FakePlugin plugin = _FakePlugin();
      await pumpGranted(tester, plugin);
      plugin.calls.clear();

      await tester.ensureVisible(find.text('Test Pattern'));
      await tester.tap(find.text('Test Pattern'));
      await tester.pump();
      expect(plugin.methods, <String>['stop', 'setPipeline', 'play']);
      expect(plugin.pipelines.single, contains('pattern=ball'));
      expect(find.text('Playing'), findsOneWidget);

      await unmountApp(tester);
    },
    variant: android,
  );

  testWidgets('a camera that stops is told, and Retry starts it again', (
    WidgetTester tester,
  ) async {
    final _FakePlugin plugin = _FakePlugin();
    await pumpGranted(tester, plugin);
    expect(find.text(_retry(tester)), findsNothing);

    plugin.silence = 'no frame for 5012 ms';
    await tester.pump(PluginPipelineController.checkEvery);
    await tester.pump();
    expect(
      find.text('The picture stopped: no frame for 5012 ms'),
      findsOneWidget,
    );
    expect(_status(tester), _stopped(tester));

    plugin
      ..silence = null
      ..calls.clear();
    await tester.tap(find.text(_retry(tester)));
    await tester.pump();
    expect(plugin.methods, <String>['stop', 'setPipeline', 'play']);
    expect(find.text('Playing'), findsOneWidget);

    await unmountApp(tester);
  }, variant: android);

  testWidgets('in the background the page gives the camera back', (
    WidgetTester tester,
  ) async {
    final _FakePlugin plugin = _FakePlugin();
    await pumpGranted(tester, plugin);
    plugin.calls.clear();

    <AppLifecycleState>[
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ].forEach(tester.binding.handleAppLifecycleStateChanged);
    await tester.pump();
    expect(plugin.methods, <String>['stop']);

    // In a split screen the return can end here, with the focus in the other app.
    <AppLifecycleState>[
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
    ].forEach(tester.binding.handleAppLifecycleStateChanged);
    await tester.pump();
    expect(plugin.methods, <String>['stop', 'setPipeline', 'play']);
    expect(find.text('Playing'), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(plugin.methods, hasLength(3), reason: 'it plays already');

    await unmountApp(tester);
  }, variant: android);

  testWidgets(
    'a pause the plugin refuses is reported and the stream plays on',
    (WidgetTester tester) async {
      final _FakePlugin plugin = _FakePlugin(refused: <String>{'pause'});
      await pumpGranted(tester, plugin);

      await tester.tap(find.text('Pause'));
      await tester.pump();
      expect(find.textContaining('pause refused'), findsOneWidget);
      expect(find.text('Playing'), findsOneWidget);

      await unmountApp(tester);
    },
    variant: android,
  );

  testWidgets(
    'a pipeline error no other source would fix is reported without a fallback',
    (WidgetTester tester) async {
      final _FakePlugin plugin = _FakePlugin(refused: <String>{'setPipeline'});
      await pumpGranted(tester, plugin);

      expect(plugin.methods, <String>['create', 'setPipeline']);
      expect(
        find.text('This video source does not work: setPipeline refused'),
        findsOneWidget,
      );
      expect(_status(tester), _stopped(tester));

      await unmountApp(tester);
    },
    variant: android,
  );

  testWidgets('a source off the fallback chain reports its own error', (
    WidgetTester tester,
  ) async {
    final _FakePlugin plugin = _FakePlugin(missing: <String>{'ahc2src'});
    await pumpGranted(tester, plugin);
    plugin.calls.clear();

    await tester.ensureVisible(find.text('Camera (ahc2src)'));
    await tester.tap(find.text('Camera (ahc2src)'));
    await tester.pump();
    expect(plugin.methods, isNot(contains('diagnose')));
    expect(
      find.text('This video source does not work: no element "ahc2src"'),
      findsOneWidget,
    );

    await unmountApp(tester);
  }, variant: android);

  group('Android', () {
    testWidgets(
      'with the camera granted it plays the camera at the android size',
      (WidgetTester tester) async {
        await grant(tester);
        final _FakePlugin plugin = _FakePlugin();
        await pumpStreamPageApp(tester, plugin.handle);

        expect(plugin.methods.take(3), <String>[
          'create',
          'setPipeline',
          'play',
        ]);
        // webrtc_settings.json's android block.
        expect(plugin.calls.first.arguments, <int>[320, 240]);
        expect(plugin.pipelines.single, startsWith('ahcsrc ! '));
        expect(find.byType(Texture), findsOneWidget);

        await unmountApp(tester);
      },
      variant: android,
    );

    testWidgets('the Camera2 button asks for ahc2src, not the test pattern', (
      WidgetTester tester,
    ) async {
      await grant(tester);
      final _FakePlugin plugin = _FakePlugin();
      await pumpStreamPageApp(tester, plugin.handle);
      plugin.calls.clear();

      await tester.ensureVisible(find.text('Camera (ahc2src)'));
      await tester.tap(find.text('Camera (ahc2src)'));
      await tester.pump();
      expect(plugin.pipelines.single, startsWith('ahc2src ! '));

      await unmountApp(tester);
    }, variant: android);

    testWidgets(
      'without the camera permission it says so once, and Retry asks again and starts once granted',
      (WidgetTester tester) async {
        final _FakePermissions permissions = await grant(
          tester,
          PermissionStatus.denied,
        );
        final _FakePlugin plugin = _FakePlugin();
        await pumpStreamPageApp(tester, plugin.handle);

        expect(plugin.methods, isEmpty);
        expect(
          find.textContaining('Camera permission is required'),
          findsOneWidget,
        );
        // The denied permission showed "Error creating texture (null id)" beside its own text.
        expect(find.textContaining('texture'), findsNothing);
        expect(find.text(_openSettings(tester)), findsNothing);
        expect(permissions.settingsOpened, isFalse);

        await tester.ensureVisible(find.text(_retry(tester)));
        await tester.tap(find.text(_retry(tester)));
        await pumpAWhile(tester);
        expect(permissions.requests, 2);
        expect(plugin.methods, isEmpty);

        permissions.status = PermissionStatus.granted;
        await tester.ensureVisible(find.text(_retry(tester)));
        await tester.tap(find.text(_retry(tester)));
        await pumpAWhile(tester);
        expect(plugin.methods, contains('create'));
        expect(
          find.textContaining('Camera permission is required'),
          findsNothing,
        );

        await unmountApp(tester);
      },
      variant: android,
    );

    testWidgets(
      'a permanently denied camera offers the settings and opens them only on a tap; the return to the app retries',
      (WidgetTester tester) async {
        final _FakePermissions permissions = await grant(
          tester,
          PermissionStatus.permanentlyDenied,
        );
        final _FakePlugin plugin = _FakePlugin();
        await pumpStreamPageApp(tester, plugin.handle);

        expect(plugin.methods, isEmpty);
        expect(permissions.settingsOpened, isFalse);
        await tester.ensureVisible(find.text(_openSettings(tester)));
        await tester.tap(find.text(_openSettings(tester)));
        await pumpAWhile(tester);
        expect(permissions.settingsOpened, isTrue);

        permissions.status = PermissionStatus.granted;
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await pumpAWhile(tester);
        expect(permissions.requests, 2);
        expect(plugin.methods, contains('create'));

        await unmountApp(tester);
      },
      variant: android,
    );

    testWidgets(
      'a texture it cannot create says so with no WebRTC promise, and Retry creates again',
      (WidgetTester tester) async {
        await grant(tester);
        final _FakePlugin plugin = _FakePlugin(createFails: true);
        await pumpStreamPageApp(tester, plugin.handle);

        expect(
          find.textContaining('The video texture could not be created'),
          findsOneWidget,
        );
        expect(find.textContaining('WebRTC'), findsNothing);
        expect(find.textContaining('Camera permission'), findsNothing);
        expect(find.byType(Texture), findsNothing);

        await tester.ensureVisible(find.text(_retry(tester)));
        await tester.tap(find.text(_retry(tester)));
        await pumpAWhile(tester);
        expect(plugin.methods.where((m) => m == 'create'), hasLength(2));

        await unmountApp(tester);
      },
      variant: android,
    );
  });

  group('with a detector in the APK', () {
    final _FakeCore core = _FakeCore();
    setUpAll(() => RustLib.initMock(api: core));
    tearDownAll(RustLib.dispose);

    testWidgets(
      'the class picker and the threshold change the boxes, and the line names the pace and the engine',
      (WidgetTester tester) async {
        final WebcamControl control = WebcamControl.instance;
        addTearDown(
          () => control.remember(scoreThreshold: 0.4, classes: const <int>[0]),
        );
        await grant(tester);
        await pumpStreamPageApp(
          tester,
          _FakePlugin(detector: '/files/detector.onnx').handle,
        );
        List<String> boxes() => <String>[
          for (final OverlayBox box
              in tester
                      .widgetList<DetectionOverlay>(
                        find.byType(DetectionOverlay, skipOffstage: false),
                      )
                      .firstOrNull
                      ?.frame
                      .boxes ??
                  const <OverlayBox>[])
            box.label,
        ];
        const Duration beat = Duration(milliseconds: 500);
        await tester.pump(beat);
        await tester.pump();
        expect(boxes(), <String>['person'], reason: 'the desktop\'s default');

        await tester.ensureVisible(
          find.byKey(const ValueKey<String>('classPicker')),
        );
        await tester.tap(find.byKey(const ValueKey<String>('classPicker')));
        await pumpAWhile(tester);
        await tester.tap(find.byKey(const ValueKey<String>('classAll')));
        await tester.pump(beat);
        await pumpAWhile(tester);
        expect(boxes(), <String>['person', 'cat']);

        tester
            .widget<Slider>(
              find.byKey(const ValueKey<String>('thresholdSlider')),
            )
            .onChanged!(0.7);
        await tester.pump(beat);
        await pumpAWhile(tester);
        expect(boxes(), <String>['person']);
        expect(find.byType(DetectionControls), findsOneWidget);

        addTearDown(() => control.remember(device: autoDevice));
        expect(core.devices.last, autoDevice);
        tester
            .widget<ExecutionProviderPicker>(
              find.byType(ExecutionProviderPicker, skipOffstage: false),
            )
            .onChanged('xnnpack');
        await tester.pump(beat);
        await pumpAWhile(tester);
        expect(core.devices.last, 'xnnpack', reason: 'from the next frame on');

        final DetectionStats stats = tester.widget<DetectionStats>(
          find.byKey(const Key('frame-detection')),
        );
        expect(stats.engine, 'ort on xnnpack · detector.onnx');
        expect(stats.count, 1);
        expect(stats.ms, isNotNull);

        await unmountApp(tester);
      },
      variant: android,
    );
  });

  testWidgets('a platform without a native path shows the WebRTC stand-in', (
    WidgetTester tester,
  ) async {
    final _FakePlugin plugin = _FakePlugin();
    await pumpStreamPageApp(tester, plugin.handle);

    expect(plugin.methods, isEmpty);
    expect(
      find.text('The WebRTC stream plays only in the web app.'),
      findsOneWidget,
    );

    await unmountApp(tester);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('macOS, no target, starts no plugin pipeline', (
    WidgetTester tester,
  ) async {
    final _FakePlugin plugin = _FakePlugin();
    await pumpStreamPageApp(tester, plugin.handle);

    expect(plugin.methods, isEmpty);
    expect(find.byType(Texture), findsNothing);

    await unmountApp(tester);
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  test('the variant leaves no platform override behind', () {
    expect(debugDefaultTargetPlatformOverride, isNull);
  });
}
