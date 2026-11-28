import 'dart:async';
import 'dart:typed_data';

import 'package:anthology/Pages/Footer/default_footer_config.dart';
import 'package:anthology/Pages/Footer/footer.dart';
import 'package:anthology/Pages/Home/default_home_config.dart';
import 'package:anthology/app_attributes.dart';
import 'package:anthology/app_settings.dart';
import 'package:anthology/constants.dart';
import 'package:anthology/material_compatibility.dart';
import 'package:anthology/user_settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/ImageDetectionPage/image_detection_page.dart';
import 'package:omni_accelerant/Pages/omni_screen_configurations.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/inference/inference_backend.dart';

import 'support/detect_reply.dart';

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
  Future<InferenceProbe> detect(Uint8List image, {double threshold = 0.4}) {
    images.add((image, threshold));
    return _next('detect');
  }

  @override
  Future<InferenceProbe> detectFrame(
    CameraFrame frame, {
    double threshold = 0.4,
  }) => _next('detectFrame');

  @override
  void dispose() {}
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

Future<void> _pump(
  WidgetTester tester,
  _FakeBackend backend, {
  Future<Uint8List?> Function()? pick,
  void Function()? stopDrops,
}) async {
  tester.view.physicalSize = const Size(1280, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final userSettings = UserSettings(
    socialMediaLinksConfig: const {},
    businessEmail: 'test@example.com',
    myQuotation: '',
    firstName: 'Jane',
    lastName: 'Doe',
    aboutMeFileDe: 'about_de.md',
    aboutMeFileEn: 'about_en.md',
    assetPathImgOfMe: 'me.jpg',
  );
  final footerConfig = DefaultFooterConfig();
  final appAttributes = AppAttributes(
    footerConfig: footerConfig,
    homeConfig: DefaultHomeConfig(),
    appSettings: AppSettings(
      appNameDe: 'OmniAccelerANT',
      appNameEn: 'OmniAccelerANT',
      appTitleDe: 'OmniAccelerANT',
      appTitleEn: 'OmniAccelerANT',
      disableFooter: true,
    ),
    userSettings: userSettings,
    screenConfigurations: OmniScreenConfigurations(blogPageConfigs: const []),
    railAnimation: CurvedAnimation(
      parent: kAlwaysCompleteAnimation,
      curve: Curves.linear,
    ),
    showMediumSizeLayout: false,
    showLargeSizeLayout: false,
    colorSelected: ColorSeed.baseColor,
    useLightMode: true,
  );
  await tester.pumpWidget(
    MaterialApp(
      builder: anthologyMaterialBuilder,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...anthologyLocalizationsDelegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('en'),
      home: Scaffold(
        body: ImageDetectionPage(
          appAttributes: appAttributes,
          footer: Footer(
            footerPagesConfigs: const [],
            userSettings: userSettings,
            footerConfig: footerConfig,
          ),
          backend: backend,
          pickImage: pick ?? () async => _png,
          listenForDrops: (onImage) {
            dropped = onImage;
            return stopDrops ?? () {};
          },
        ),
      ),
    ),
  );
}

void Function(Uint8List)? dropped;

FilledButton _pickButton(WidgetTester tester) =>
    tester.widget<FilledButton>(find.byKey(const Key('detection-pick')));

void main() {
  testWidgets(
    'the page plans first, then detects a picked image and draws its boxes',
    (tester) async {
      final backend = _FakeBackend();
      await _pump(tester, backend);
      expect(backend.calls, [
        'plan',
      ], reason: 'opening the page fetches no build');
      expect(find.text('Probing this browser…'), findsOneWidget);

      backend.answers.single.complete(
        InferenceProbe.fromReply({
          'ok': true,
          'provenance': loaderProvenance({'ort_web': null, 'verified': false}),
        }),
      );
      await tester.pump();
      expect(find.text('not loaded yet'), findsOneWidget);

      await tester.tap(find.byKey(const Key('detection-pick')));
      await tester.pump();
      expect(backend.calls, ['plan', 'detect']);
      expect(backend.images.single.$1, _png);
      expect(backend.images.single.$2, 0.4);
      expect(find.text('Detecting…'), findsOneWidget);

      backend.answers.last.complete(InferenceProbe.fromReply(detectReply()));
      await tester.pump();
      expect(find.byKey(const Key('detection-boxes')), findsOneWidget);
      expect(
        find.text('2 found in 531 ms on the CPU (WebAssembly)'),
        findsOneWidget,
      );
      expect(find.text('cat · 93 %'), findsOneWidget);
      expect(
        find.text('deim_dfine_n_coco · deim_dfine_n_coco-v2 · 0bf16e851fd6'),
        findsOneWidget,
      );
    },
  );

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
}
