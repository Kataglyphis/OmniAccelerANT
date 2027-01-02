// The Windows and Linux camera page talks to the Rust core and the plugin's texture; only the Linux lane's Xvfb run reached it before.
@TestOn('vm')
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:anthology/Widgets/Detection/detection_frame.dart';
import 'package:omni_accelerant/Pages/StreamPage/rust_webcam_view.dart';
import 'package:omni_accelerant/Pages/StreamPage/webcam_control.dart';
import 'package:anthology/Widgets/Detection/detection_overlay.dart';
import 'package:omni_accelerant/src/camera_view/detection_stats.dart';
import 'package:omni_accelerant/src/inference/execution_providers.dart';
import 'package:omni_accelerant/src/rust/api/onnx.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/rust/api/webcam.dart';
import 'package:omni_accelerant/src/rust/frb_generated.dart';
import 'package:omni_accelerant/src/profiling/profiling_recorder.dart';
import 'package:kataglyphis_native_inference/kataglyphis_native_inference.dart';

const MethodChannel _plugin = NativeInferenceChannel.channel;

/// Stands in for the Rust core's webcam API: hands out cameras and records every session.
class _FakeRustApi extends Fake implements RustLibApi {
  List<CameraDesc> cameras = const <CameraDesc>[];
  Object? listError;
  final List<WebcamStreamConfig> started = <WebcamStreamConfig>[];
  int stops = 0;
  int probes = 0;
  StreamController<DetectionEvent>? session;

  void reset() {
    cameras = const <CameraDesc>[];
    listError = null;
    listingGate = null;
    started.clear();
    stops = 0;
    session = null;
  }

  /// The app's own probe; the page must not run it before a click.
  @override
  Future<List<InferenceDevice>> crateApiOnnxInferenceDevices() async {
    probes++;
    return const <InferenceDevice>[
      InferenceDevice(name: 'cpu', kind: 'cpu', loads: true),
    ];
  }

  /// Holds the next listing until completed, as the core's device monitor takes about a second.
  Completer<void>? listingGate;

  @override
  Future<List<CameraDesc>> crateApiWebcamListCameras() async {
    await listingGate?.future;
    final Object? error = listError;
    if (error != null) throw error;
    return cameras;
  }

  @override
  Stream<DetectionEvent> crateApiWebcamStartWebcamInference({
    required WebcamStreamConfig config,
  }) {
    started.add(config);
    session = StreamController<DetectionEvent>();
    return session!.stream;
  }

  @override
  void crateApiWebcamStopWebcamInference() => stops++;

  /// A core without probes, as in a release.
  @override
  String crateApiProfilingProfilingMarker() => '';

  @override
  double crateApiWebcamDefaultScoreThreshold() => 0.25;

  /// Enough names to pick class 15; the real list comes from the core.
  @override
  List<String> crateApiOnnxDetectorLabels() => <String>[
    for (int id = 0; id < 16; id++) id == 15 ? 'cat' : 'class $id',
  ];
}

DetectionEvent _event({
  required int boxes,
  double fps = 0,
  double ms = 0,
  String provider = 'cpu',
  String model = 'detector.onnx',
}) => DetectionEvent(
  detections: <DetectionBox>[
    for (int i = 0; i < boxes; i++)
      DetectionBox(
        x1: 10,
        y1: 10,
        x2: 50,
        y2: 50,
        score: 0.8,
        classId: PlatformInt64Util.from(15),
      ),
  ],
  backend: 'ort',
  executionProvider: provider,
  model: model,
  frameSequence: BigInt.one,
  ptsMs: null,
  inferenceMs: ms,
  fps: fps,
);

/// Class ids as plain ints; the bridge's Int64List holds BigInt on every platform.
List<int> _ids(Int64List classes) => <int>[for (final c in classes) c.toInt()];

/// Mounts the view at 640x480 in [window]; `create` answers [textureId], or fails when it is null. Without [webcam] it
/// shows the test pattern, which needs no list of cameras.
Future<List<MethodCall>> _pump(
  WidgetTester tester, {
  int? textureId = 9,
  WebcamControl? control,
  ExecutionProviders? providers,
  bool webcam = false,
  Size window = const Size(1280, 1600),
  Locale locale = const Locale('en'),
}) async {
  final List<MethodCall> calls = <MethodCall>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(_plugin, (
    MethodCall call,
  ) async {
    calls.add(call);
    if (textureId == null) {
      throw PlatformException(code: 'texture', message: 'no registrar');
    }
    return textureId;
  });
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      _plugin,
      null,
    ),
  );
  tester.view.physicalSize = window;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: locale,
      home: Scaffold(
        body: SingleChildScrollView(
          child: RustWebcamView(
            width: 640,
            height: 480,
            control: control,
            providers: providers,
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  if (!webcam) {
    await tester.tap(find.byType(ChoiceChip).last);
    await tester.pump();
  }
  return calls;
}

void main() {
  final _FakeRustApi rust = _FakeRustApi();
  setUpAll(() => RustLib.initMock(api: rust));
  setUp(rust.reset);

  testWidgets('Start streams the test pattern into the texture it created', (
    WidgetTester tester,
  ) async {
    final WebcamControl control = WebcamControl();
    final List<MethodCall> calls = await _pump(tester, control: control);
    expect(calls.single.method, 'create');
    expect(calls.single.arguments, <int>[640, 480]);
    expect(find.byType(Texture), findsOneWidget);
    expect(find.text('Stopped'), findsOneWidget);

    await tester.enterText(find.byType(TextField), ' models/cat.onnx ');
    await tester.tap(find.text('Start'));
    await tester.pump();

    final WebcamStreamConfig config = rust.started.single;
    expect(config.useTestSource, isTrue);
    expect(config.deviceIndex, isNull);
    expect((config.width, config.height, config.framerate), (640, 480, 30));
    expect(config.modelPath, 'models/cat.onnx');
    expect(control.modelPath, 'models/cat.onnx', reason: 'for Profiling');
    expect(config.scoreThreshold, 0.25);
    expect(config.textureId, 9);
    expect(config.device, 'auto');
    expect(rust.probes, 0, reason: 'the probe would delay the first frame');

    rust.session!.add(_event(boxes: 2, fps: 29.5, ms: 12.3));
    await tester.pump();
    expect(find.text('29.5 fps · 12 ms per frame · 2 found'), findsOneWidget);

    final int stopsBefore = rust.stops;
    await tester.tap(find.text('Stop'));
    await tester.pump();
    expect(rust.stops, stopsBefore + 1);
    expect(rust.session!.hasListener, isFalse);
    expect(find.textContaining('Stopped'), findsOneWidget);
  });

  testWidgets('a running recording takes each processed camera frame', (
    WidgetTester tester,
  ) async {
    ProfilingRecorder.instance.start();
    addTearDown(ProfilingRecorder.instance.stop);
    await _pump(tester);
    await tester.tap(find.text('Start'));
    await tester.pump();

    rust.session!.add(_event(boxes: 2, fps: 29.5, ms: 12.3));
    await tester.pump();
    final ProfileSpan span = ProfilingRecorder.instance.spans.singleWhere(
      (ProfileSpan span) => span.step == ProfileStep.detection,
    );
    expect(span.durationUs, 12300);
    expect(span.args, <String, num>{
      'frame': 1,
      'fps': 29.5,
      'detections': 2,
    }, reason: 'the number joins it with the steps that the core measured');

    await tester.tap(find.text('Stop'));
    await tester.pump();
  });

  testWidgets(
    'person is the default class and the picked classes reach the core',
    (WidgetTester tester) async {
      await _pump(tester);
      await tester.tap(find.text('Start'));
      await tester.pump();
      expect(_ids(rust.started.single.classes), <int>[0]);

      await tester.tap(find.text('Stop'));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey<String>('classPicker')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('cat').last);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('2 classes'), findsOneWidget);
      await tester.tap(find.text('Start'));
      await tester.pump();
      expect(_ids(rust.started.last.classes), <int>[0, 15]);

      await tester.tap(find.text('Stop'));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey<String>('classPicker')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('classAll')));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Start'));
      await tester.pump();
      expect(
        _ids(rust.started.last.classes),
        isEmpty,
        reason: 'no class picked keeps every class',
      );
    },
  );

  testWidgets('each event names its backend and execution provider', (
    WidgetTester tester,
  ) async {
    await _pump(tester);
    await tester.tap(find.text('Start'));
    await tester.pump();
    final DetectionEvent event = _event(boxes: 1);
    expect(event.executionProvider, 'cpu');
    rust.session!.add(event);
    await tester.pump();
    expect(find.text('ort on cpu · detector.onnx'), findsOneWidget);

    rust.session!.add(_event(boxes: 1, provider: 'xnnpack'));
    await tester.pump();
    expect(find.text('ort on xnnpack · detector.onnx'), findsOneWidget);
  });

  testWidgets(
    'a probed device reaches the core, the chip names what ran, and a running session keeps its device',
    (WidgetTester tester) async {
      final WebcamControl control = WebcamControl();
      final ExecutionProviders providers = ExecutionProviders(
        devices: () async => const <InferenceDevice>[
          InferenceDevice(name: 'cpu', kind: 'cpu', loads: true),
          InferenceDevice(
            name: 'cuda',
            kind: 'gpu',
            loads: false,
            reason: 'no driver',
          ),
          InferenceDevice(name: 'directml', kind: 'gpu', loads: true),
        ],
        textProviders: () async => const <String>['cpu', 'dml'],
      );
      await _pump(tester, control: control, providers: providers);
      await tester.tap(find.byKey(const ValueKey<String>('epProbe')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('epPicker')));
      await tester.pumpAndSettle();
      expect(find.textContaining('CUDA'), findsNothing);
      await tester.tap(find.text('GPU (DirectML)').last);
      await tester.pumpAndSettle();
      expect(control.device, 'directml');

      await tester.tap(find.text('Start'));
      await tester.pump();
      expect(rust.started.single.device, 'directml');
      rust.session!.add(_event(boxes: 1, provider: 'directml'));
      await tester.pump();
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('inferenceProvider')),
            )
            .data,
        'ort on directml · detector.onnx',
      );
      final DropdownButton<String> picker = tester.widget(
        find.byKey(const ValueKey<String>('epPicker')),
      );
      expect(picker.onChanged, isNull);
      await tester.tap(find.text('Stop'));
      await tester.pump();
    },
  );

  testWidgets('Start alone asks the core for cameras and streams the first', (
    WidgetTester tester,
  ) async {
    rust.cameras = const <CameraDesc>[
      CameraDesc(index: 2, name: 'C270'),
      CameraDesc(index: 5, name: 'Pi camera'),
    ];
    await _pump(tester, webcam: true);
    expect(find.text('2: C270'), findsNothing, reason: 'listed on a tap only');

    await tester.tap(find.text('Start'));
    await tester.pump();
    expect(find.text('2: C270'), findsOneWidget);
    expect(rust.started.single.useTestSource, isFalse);
    expect(rust.started.single.deviceIndex, 2);
  });

  testWidgets('Start without a camera says so and offers the test pattern', (
    WidgetTester tester,
  ) async {
    await _pump(tester, webcam: true);
    await tester.tap(find.text('Start'));
    await tester.pump();
    expect(find.textContaining('No camera found'), findsOneWidget);
    expect(rust.started, isEmpty);

    await tester.tap(find.text('Start'));
    await tester.pump();
    expect(rust.started.single.useTestSource, isTrue);
    expect(find.textContaining('No camera found'), findsNothing);
  });

  testWidgets('a start while it looks for cameras begins one session', (
    WidgetTester tester,
  ) async {
    rust.cameras = const <CameraDesc>[CameraDesc(index: 0, name: 'C270')];
    rust.listingGate = Completer<void>();
    final WebcamControl control = WebcamControl();
    await _pump(tester, webcam: true, control: control);
    control
      ..start()
      ..start();
    await tester.pump();
    expect(rust.started, isEmpty);

    rust.listingGate!.complete();
    await tester.pump();
    expect(rust.started, hasLength(1));
  });

  testWidgets('an ordinary window shows Start and the whole picture', (
    WidgetTester tester,
  ) async {
    await _pump(tester, webcam: true, window: const Size(1280, 720));
    final Rect picture = tester.getRect(find.byType(DetectionFrame));
    expect(tester.getRect(find.text('Start')).bottom, lessThan(picture.top));
    expect(picture.bottom, lessThan(720));
    expect(picture.width / picture.height, moreOrLessEquals(4 / 3));
  });

  testWidgets('the field says what to do until the first picture is there', (
    WidgetTester tester,
  ) async {
    final Finder hint = find.textContaining('Press Start. The picture');
    await _pump(tester);
    expect(hint, findsOneWidget);

    await tester.tap(find.text('Start'));
    await tester.pump();
    expect(hint, findsNothing);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    rust.session!.add(_event(boxes: 1, fps: 30, ms: 10));
    await tester.pump();
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsNothing);

    await tester.tap(find.text('Stop'));
    await tester.pump();
    expect(hint, findsNothing, reason: 'the last picture stays');
  });

  testWidgets('classes and boxes carry the name in the language of the app', (
    WidgetTester tester,
  ) async {
    final WebcamControl control = WebcamControl()..remember(classes: <int>[15]);
    await _pump(tester, control: control, locale: const Locale('de'));
    expect(find.text('Katze'), findsOneWidget);

    await tester.tap(find.text('Start'));
    await tester.pump();
    rust.session!.add(_event(boxes: 1, fps: 30, ms: 10));
    await tester.pump();
    final LiveDetectionOverlay overlay = tester.widget(
      find.byType(LiveDetectionOverlay),
    );
    expect(overlay.frame.value.boxes.single.label, 'Katze');
  });

  testWidgets('a listing in progress keeps the refresh button off', (
    WidgetTester tester,
  ) async {
    rust.cameras = const <CameraDesc>[CameraDesc(index: 0, name: 'C270')];
    rust.listingGate = Completer<void>();
    await _pump(tester);

    IconButton refresh() => tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, Icons.refresh),
    );
    await tester.tap(find.byTooltip('Refresh cameras'));
    await tester.pump();
    expect(refresh().onPressed, isNull);

    rust.listingGate!.complete();
    await tester.pump();
    expect(refresh().onPressed, isNotNull);
    expect(find.text('0: C270'), findsOneWidget);
  });

  testWidgets('a failed enumeration and a failed session show their error', (
    WidgetTester tester,
  ) async {
    rust.listError = 'no V4L2 devices';
    await _pump(tester);

    await tester.tap(find.byTooltip('Refresh cameras'));
    await tester.pump();
    expect(
      find.text('Looking for cameras failed: no V4L2 devices'),
      findsOneWidget,
    );

    await tester.tap(find.text('Start'));
    await tester.pump();
    rust.session!.addError('the pipeline stopped');
    await tester.pump();
    expect(find.text('the pipeline stopped'), findsOneWidget);
    expect(find.textContaining('Stopped'), findsOneWidget);
  });

  testWidgets('a session the core closes before its first frame says so', (
    WidgetTester tester,
  ) async {
    await _pump(tester);
    await tester.tap(find.text('Start'));
    await tester.pump();
    expect(_state(tester), CameraRunState.running);

    // What a refused start looks like from Dart: the stream just ends.
    await rust.session!.close();
    await tester.pump();
    expect(
      find.textContaining('ended before the first picture'),
      findsOneWidget,
    );
    expect(find.textContaining('Stopped'), findsOneWidget);
  });

  testWidgets('a session that ends after frames keeps the error it was given', (
    WidgetTester tester,
  ) async {
    await _pump(tester);
    await tester.tap(find.text('Start'));
    await tester.pump();
    rust.session!.add(_event(boxes: 1, fps: 10, ms: 90));
    await tester.pump();

    rust.session!.addError('camera unplugged');
    await rust.session!.close();
    await tester.pump();
    expect(find.text('camera unplugged'), findsOneWidget);
    expect(find.textContaining('first picture'), findsNothing);
  });

  testWidgets('a stopped session leaves no boxes or rates behind', (
    WidgetTester tester,
  ) async {
    await _pump(tester);
    await tester.tap(find.text('Start'));
    await tester.pump();
    rust.session!.add(_event(boxes: 2, fps: 29.5, ms: 12.3));
    await tester.pump();
    DetectionOverlayPainter overlay() =>
        tester
                .widget<CustomPaint>(
                  find.byWidgetPredicate(
                    (Widget w) =>
                        w is CustomPaint &&
                        w.painter is DetectionOverlayPainter,
                  ),
                )
                .painter!
            as DetectionOverlayPainter;
    expect(overlay().frame.boxes, hasLength(2));
    // TP-W9.2: the native webcam draws through the same frame, overlay and stats as the browser's.
    expect(find.byType(DetectionFrame), findsOneWidget);
    expect(find.byType(LiveDetectionOverlay), findsOneWidget);
    expect(find.byType(DetectionStats), findsOneWidget);

    await tester.tap(find.text('Stop'));
    await tester.pump();
    expect(find.text('Stopped'), findsOneWidget);
    expect(overlay().frame.boxes, isEmpty);
  });

  testWidgets('an enumeration error outlives the next detection event', (
    WidgetTester tester,
  ) async {
    await _pump(tester);
    await tester.tap(find.text('Start'));
    await tester.pump();

    rust.listError = 'no V4L2 devices';
    await tester.tap(find.byTooltip('Refresh cameras'));
    await tester.pump();
    rust.session!.add(_event(boxes: 1, fps: 30, ms: 10));
    await tester.pump();
    expect(
      find.text('Looking for cameras failed: no V4L2 devices'),
      findsOneWidget,
    );
    expect(find.textContaining('30.0 fps'), findsOneWidget);
  });

  testWidgets('before the first event the model is being prepared', (
    WidgetTester tester,
  ) async {
    await _pump(tester);
    await tester.tap(find.text('Start'));
    await tester.pump(RustWebcamView.stallAfter + const Duration(seconds: 1));
    expect(find.textContaining('Preparing the model.'), findsOneWidget);
    expect(find.textContaining('no frames'), findsNothing);

    rust.session!.add(_event(boxes: 1, fps: 30, ms: 10));
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('30.0 fps'), findsOneWidget);
  });

  testWidgets('a running session without events says so, until one comes', (
    WidgetTester tester,
  ) async {
    await _pump(tester);
    await tester.tap(find.text('Start'));
    await tester.pump();
    rust.session!.add(_event(boxes: 1, fps: 30, ms: 10));
    await tester.pump(RustWebcamView.stallAfter - const Duration(seconds: 1));
    expect(find.textContaining('30.0 fps'), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Running • no frames for 5 s'), findsOneWidget);

    rust.session!.add(_event(boxes: 0, fps: 4, ms: 10));
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('4.0 fps'), findsOneWidget);
  });

  testWidgets(
    'a refresh drops a camera that is gone and says when none is left',
    (WidgetTester tester) async {
      rust.cameras = const <CameraDesc>[
        CameraDesc(index: 0, name: 'Built-in'),
        CameraDesc(index: 1, name: 'C270'),
      ];
      await _pump(tester);
      await tester.tap(find.text('Webcam'));
      await tester.pump();
      await tester.tap(find.text('0: Built-in'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('1: C270').last);
      await tester.pumpAndSettle();

      // The selected camera is unplugged: the list no longer has index 1.
      rust.cameras = const <CameraDesc>[CameraDesc(index: 0, name: 'Built-in')];
      await tester.tap(find.byTooltip('Refresh cameras'));
      await tester.pump();
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Start'));
      await tester.pump();
      expect(rust.started.single.deviceIndex, 0);
      await tester.tap(find.text('Stop'));
      await tester.pump();

      rust.cameras = const <CameraDesc>[];
      await tester.tap(find.byTooltip('Refresh cameras'));
      await tester.pump();
      expect(find.textContaining('No camera found'), findsOneWidget);
      await tester.tap(find.text('Start'));
      await tester.pump();
      expect(rust.started.last.useTestSource, isTrue);
      expect(rust.started.last.deviceIndex, isNull);
    },
  );

  testWidgets('without a texture Start says so and starts nothing', (
    WidgetTester tester,
  ) async {
    await _pump(tester, textureId: null);
    expect(find.textContaining('no registrar'), findsOneWidget);
    expect(find.byType(Texture), findsNothing);

    await tester.tap(find.text('Start'));
    await tester.pump();
    expect(find.textContaining('not ready yet'), findsOneWidget);
    expect(rust.started, isEmpty);
  });

  testWidgets(
    'the shared control starts, retunes and stops the open page, and is closed with it',
    (WidgetTester tester) async {
      final control = WebcamControl();
      expect(control.start, throwsStateError, reason: 'no page, no session');
      await _pump(tester, control: control);
      expect(control.pageOpen, isTrue);
      control.start();
      await tester.pump();
      expect(
        (control.running, rust.started.single.scoreThreshold),
        (true, 0.25),
      );
      control
        ..setThreshold(0.5)
        ..setClasses(<int>[15]);
      await tester.pump();
      expect(rust.started.map((c) => c.scoreThreshold), <double>[
        0.25,
        0.5,
        0.5,
      ]);
      expect(_ids(rust.started.last.classes), <int>[15]);
      control.stop();
      await tester.pump();
      expect(control.running, isFalse);
      await tester.pumpWidget(const SizedBox());
      expect(control.pageOpen, isFalse);
      control.setThreshold(0.3);
      expect(
        rust.started,
        hasLength(3),
        reason: 'a closed page starts nothing',
      );
    },
  );

  testWidgets('leaving the page stops the core', (WidgetTester tester) async {
    await _pump(tester);
    await tester.tap(find.text('Start'));
    await tester.pump();
    final int stopsBefore = rust.stops;

    await tester.pumpWidget(const SizedBox());
    expect(rust.stops, stopsBefore + 1);
    expect(rust.session!.hasListener, isFalse);
  });
}

CameraRunState _state(WidgetTester tester) =>
    tester.widget<DetectionStats>(find.byType(DetectionStats)).state;
