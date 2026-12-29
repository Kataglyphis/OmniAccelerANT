import 'dart:async';
import 'dart:typed_data';

import 'package:anthology_test_support/fake_file_actions.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:anthology/Widgets/Detection/detection_frame.dart';
import 'package:omni_accelerant/Pages/ImageDetectionPage/image_detection_page.dart';
import 'package:omni_accelerant/Pages/ImageDetectionPage/detector_backend_picker.dart';
import 'package:omni_accelerant/src/inference/inference_backend.dart';
import 'package:omni_accelerant/src/inference/text_engine.dart';
import 'package:omni_accelerant/src/rust/frb_generated.dart';

import 'support/detect_reply.dart';
import 'support/fake_detector_labels.dart';
import 'support/image_page_app.dart';

import 'package:omni_accelerant/src/camera/local_camera_api.dart';

import 'support/loader_provenance.dart';

/// A backend whose answers the test hands out one by one.
class _FakeBackend implements InferenceBackend {
  final List<String> calls = [];
  final List<Completer<InferenceProbe>> answers = [];
  final List<(Uint8List, double)> images = [];

  Future<InferenceProbe> _next(String op) {
    calls.add(op);
    final answer = Completer<InferenceProbe>();
    answers.add(answer);
    return answer.future;
  }

  @override
  Future<InferenceProbe> plan() => _next('plan');

  @override
  Future<InferenceProbe> load() => _next('load');

  @override
  Future<InferenceProbe> detect(Uint8List image, {required double threshold}) {
    images.add((image, threshold));
    return _next('detect');
  }

  @override
  Future<InferenceProbe> classNames() async => const InferenceProbe();

  @override
  Future<InferenceProbe> detectFrame(
    CameraFrame frame, {
    required double threshold,
  }) => _next('detectFrame');

  bool disposed = false;

  @override
  void dispose() => disposed = true;
}

/// A 1x1 PNG, so Image.memory has real bytes to decode.
final Uint8List _png = Uint8List.fromList(const [
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x48,
  0x44,
  0x52, //
  0x00,
  0x00,
  0x00,
  0x01,
  0x00,
  0x00,
  0x00,
  0x01,
  0x08,
  0x06,
  0x00,
  0x00,
  0x00,
  0x1F,
  0x15,
  0xC4, //
  0x89,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x44,
  0x41,
  0x54,
  0x78,
  0x9C,
  0x63,
  0xF8,
  0xCF,
  0xC0,
  0xF0, //
  0x1F,
  0x00,
  0x05,
  0x00,
  0x01,
  0xFF,
  0x56,
  0xC7,
  0x2F,
  0x0D,
  0x00,
  0x00,
  0x00,
  0x00,
  0x49,
  0x45, //
  0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

late FakeFileActions files;

Future<void> _pump(
  WidgetTester tester,
  _FakeBackend backend, {
  void Function()? stopDrops,
}) => pumpImagePage(
  tester,
  (appAttributes, footer) => ImageDetectionPage(
    appAttributes: appAttributes,
    footer: footer,
    backend: backend,
    fileActions: files = FakeFileActions(
      picked: (name: 'two_cats.png', bytes: _png),
    ),
    listenForDrops: (onImage) {
      dropped = onImage;
      return stopDrops ?? () {};
    },
  ),
);

void Function(Uint8List)? dropped;

FilledButton _pickButton(WidgetTester tester) =>
    tester.widget<FilledButton>(find.byKey(const Key('detection-pick')));

Future<void> _openDetails(WidgetTester tester) async {
  await tester.tap(find.text('Technical details'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  setUpAll(() => RustLib.initMock(api: FakeDetectorLabelsApi()));

  testWidgets(
    'the page plans first, then detects a picked image and draws its boxes',
    (tester) async {
      final backend = _FakeBackend();
      await _pump(tester, backend);
      expect(backend.calls, [
        'plan',
      ], reason: 'opening the page fetches no build');
      expect(find.text('Checking this browser…'), findsOneWidget);

      backend.answers.single.complete(
        InferenceProbe.fromReply({
          'ok': true,
          'provenance': loaderProvenance({'ort_web': null, 'verified': false}),
        }),
      );
      await tester.pump();
      expect(find.text('not loaded yet'), findsNothing);
      await _openDetails(tester);
      expect(find.text('not loaded yet'), findsOneWidget);

      await tester.tap(find.byKey(const Key('detection-pick')));
      await tester.pump();
      expect(files.picks.single.label, 'Images');
      expect(files.picks.single.mimeTypes, contains('image/jpeg'));
      expect(backend.calls, ['plan', 'detect']);
      expect(backend.images.single.$1, _png);
      expect(backend.images.single.$2, fakeStartScore);
      expect(find.text('Detecting…'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);

      backend.answers.last.complete(InferenceProbe.fromReply(detectReply()));
      await tester.pump();
      expect(find.byKey(const Key('detection-boxes')), findsOneWidget);
      expect(find.byType(DetectionFrame), findsOneWidget);
      expect(
        find.text('2 found in 531 ms on the CPU (WebAssembly)'),
        findsOneWidget,
      );
      expect(find.text('cat 93 %'), findsOneWidget);
      expect(
        find.text('deim_dfine_n_coco · deim_dfine_n_coco-v2 · 0bf16e851fd6'),
        findsOneWidget,
      );
    },
  );

  testWidgets('an empty result names the score that nothing reached', (
    tester,
  ) async {
    final backend = _FakeBackend();
    await _pump(tester, backend);
    backend.answers.single.complete(
      InferenceProbe.fromReply({'ok': true, 'provenance': loaderProvenance()}),
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('detection-pick')));
    await tester.pump();
    backend.answers.last.complete(
      InferenceProbe.fromReply({...detectReply(), 'detections': <Object?>[]}),
    );
    await tester.pump();
    expect(
      find.text('Nothing found at $fakeStartScore or more.'),
      findsOneWidget,
    );
  });

  testWidgets('a refused detection keeps the chosen build and says why', (
    tester,
  ) async {
    final backend = _FakeBackend();
    await _pump(tester, backend);
    backend.answers.single.complete(
      InferenceProbe.fromReply({'ok': true, 'provenance': loaderProvenance()}),
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('detection-pick')));
    await tester.pump();
    backend.answers.last.complete(
      const InferenceProbe.refused(
        'model-missing',
        'models/manifest.json: HTTP 404',
      ),
    );
    await tester.pump();
    expect(
      find.text(
        'Local inference is unavailable: the model is not published here',
      ),
      findsOneWidget,
    );
    expect(
      find.text('model-missing: models/manifest.json: HTTP 404'),
      findsOneWidget,
    );
    await _openDetails(tester);
    expect(find.text('jspi · f5ff76292616a62d'), findsOneWidget);
    expect(find.byKey(const Key('detection-boxes')), findsNothing);
  });

  testWidgets(
    'a dropped image is detected, and leaving the page stops listening',
    (tester) async {
      final backend = _FakeBackend();
      var stopped = false;
      await _pump(tester, backend, stopDrops: () => stopped = true);
      backend.answers.single.complete(
        InferenceProbe.fromReply({
          'ok': true,
          'provenance': loaderProvenance(),
        }),
      );
      await tester.pump();
      dropped!(_png);
      await tester.pump();
      expect(backend.calls, ['plan', 'detect']);
      await tester.pumpWidget(const SizedBox());
      expect(stopped, isTrue);
    },
  );

  testWidgets('without a plan nothing can be picked', (tester) async {
    final backend = _FakeBackend();
    await _pump(tester, backend);
    backend.answers.single.complete(
      const InferenceProbe.refused('worker-failed', 'Failed to fetch'),
    );
    await tester.pump();
    expect(_pickButton(tester).onPressed, isNull);
  });

  group('the detector choice (TP-W4.4)', () {
    tearDown(() => browserDetectorBackend.value = BrowserTextBackend.auto);

    testWidgets(
      'a new choice plans on a fresh worker, keeps the choice and names a refusal',
      (tester) async {
        final made = <(BrowserTextBackend, _FakeBackend)>[];
        await pumpImagePage(
          tester,
          (appAttributes, footer) => ImageDetectionPage(
            appAttributes: appAttributes,
            footer: footer,
            createBackend: (detector) {
              final backend = _FakeBackend();
              made.add((detector, backend));
              return backend;
            },
            fileActions: FakeFileActions(),
            listenForDrops: (_) => () {},
          ),
        );
        expect(made.single.$1, BrowserTextBackend.auto);
        await _openDetails(tester);
        final picker = find.byKey(const Key('detector-backend'));
        expect(
          tester
              .widget<DropdownButtonFormField<BrowserTextBackend>>(picker)
              .onChanged,
          isNull,
          reason: 'no choice while the plan runs',
        );
        made.single.$2.answers.single.complete(
          InferenceProbe.fromReply({
            'ok': true,
            'provenance': loaderProvenance(),
          }),
        );
        await tester.pumpAndSettle();

        Future<void> choose(String label) async {
          await tester.tap(picker);
          await tester.pumpAndSettle();
          await tester.tap(find.text(label).last);
          await tester.pumpAndSettle();
        }

        await choose('CPU (WebAssembly)');
        expect(made.map((m) => m.$1), [
          BrowserTextBackend.auto,
          BrowserTextBackend.cpu,
        ]);
        expect(made.first.$2.disposed, isTrue);
        expect(made.last.$2.calls, ['plan']);
        expect(browserDetectorBackend.value, BrowserTextBackend.cpu);
        made.last.$2.answers.single.complete(
          InferenceProbe.fromReply({
            'ok': true,
            'provenance': loaderProvenance(),
          }),
        );
        await tester.pumpAndSettle();

        await choose('WebGPU');
        made.last.$2.answers.single.complete(
          const InferenceProbe.refused(
            'no-webgpu',
            'WebGPU is unavailable here: no adapter answered',
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.textContaining(
            'WebGPU is unavailable here: no adapter answered',
          ),
          findsOneWidget,
        );
        expect(
          tester
              .widget<FilledButton>(find.byKey(const Key('detection-pick')))
              .onPressed,
          isNull,
        );
        await tester.pumpWidget(const SizedBox());
        expect(made.last.$2.disposed, isTrue);
      },
    );
  });

  testWidgets('one button leads to the live camera', (tester) async {
    await expectCameraOpens(
      tester,
      (appAttributes, footer) => ImageDetectionPage(
        appAttributes: appAttributes,
        footer: footer,
        backend: _FakeBackend(),
      ),
    );
  });
}
