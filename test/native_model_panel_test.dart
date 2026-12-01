// The native model download panel and its store against a mocked Rust core.
@TestOn('vm')
library;

import 'dart:async';

import 'package:anthology/l10n/anthology_localizations.dart';
import 'package:anthology/material_compatibility.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge.dart'
    show AnyhowException;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_playground_controller.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_playground_page.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/browser_text_model.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/native_model_panel.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/native_model_store.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/playground_settings.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/text_client.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/l10n/app_localizations_en.dart';
import 'package:omni_accelerant/src/rust/api/text.dart';
import 'package:omni_accelerant/src/rust/api/text_models.dart';
import 'package:omni_accelerant/src/rust/frb_generated.dart';

const TextModelEntry _smol = TextModelEntry(
  name: 'smollm2',
  file: 'smollm2.tar.xz',
  sha256: 'ab',
  url: 'https://example.invalid/smollm2.tar.xz',
);
const TextModelEntry _tiny = TextModelEntry(
  name: 'tiny',
  file: 'tiny.tar.xz',
  sha256: 'cd',
  url: 'https://example.invalid/tiny.tar.xz',
);

/// The core's download surface: a catalog, what is unpacked, sizes and one download stream the test drives.
class _Models extends Fake implements RustLibApi {
  List<TextModelEntry> catalog = const <TextModelEntry>[_smol];
  Map<String, String> installed = <String, String>{};
  Map<String, int> sizes = <String, int>{'smollm2.tar.xz': 270000000};
  StreamController<TextModelEvent>? running;
  String? root;
  int cancels = 0;

  @override
  List<TextModelEntry> crateApiTextModelsTextModelCatalog() => catalog;

  @override
  String? crateApiTextModelsTextModelInstalled({
    required TextModelEntry entry,
    required String root,
  }) => installed[entry.file];

  @override
  Future<BigInt?> crateApiTextModelsTextModelSize({
    required TextModelEntry entry,
  }) async {
    final size = sizes[entry.file];
    if (size == null) throw AnyhowException('offline');
    return BigInt.from(size);
  }

  @override
  Stream<TextModelEvent> crateApiTextModelsTextModelDownload({
    required TextModelEntry entry,
    required String root,
  }) {
    this.root = root;
    running = StreamController<TextModelEvent>();
    return running!.stream;
  }

  @override
  void crateApiTextModelsTextModelCancel() => cancels++;
}

class _LocalClient implements TextClient {
  @override
  bool get localAvailable => true;

  @override
  BrowserTextModel? get browser => null;

  @override
  Stream<TextEvent> generate(
    PlaygroundSettings settings,
    List<TextMessage> messages,
  ) => const Stream<TextEvent>.empty();

  @override
  void cancel() {}
}

TextModelEvent _progress(int bytes, int? total) => TextModelEvent(
  kind: TextModelEventKind.progress,
  bytes: BigInt.from(bytes),
  total: total == null ? null : BigInt.from(total),
);

TextModelEvent _failed(TextModelFailureKind kind, String message) =>
    TextModelEvent(
      kind: TextModelEventKind.failed,
      bytes: BigInt.zero,
      failure: TextModelFailure(kind: kind, message: message),
    );

void main() {
  final api = _Models();
  setUpAll(() => RustLib.initMock(api: api));
  setUp(() {
    api
      ..catalog = const <TextModelEntry>[_smol]
      ..installed = <String, String>{}
      ..sizes = <String, int>{'smollm2.tar.xz': 270000000}
      ..running = null
      ..cancels = 0;
  });

  Future<(AiPlaygroundController, NativeModelStore)> pumpView(
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final controller = AiPlaygroundController(client: _LocalClient())
      ..updateSettings(
        const PlaygroundSettings(kind: PlaygroundSourceKind.local),
      );
    final store = NativeModelStore(root: () async => '/support/models/llm');
    addTearDown(store.dispose);
    await tester.pumpWidget(
      MaterialApp(
        builder: anthologyMaterialBuilder,
        localizationsDelegates: <LocalizationsDelegate<dynamic>>[
          AppLocalizations.delegate,
          ...anthologyLocalizationsDelegates,
          AnthologyLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: AiPlaygroundView(controller: controller, models: store),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return (controller, store);
  }

  testWidgets(
    'the catalog shows the size, a download streams progress, and the model is used',
    (tester) async {
      final (controller, _) = await pumpView(tester);
      expect(find.text('smollm2: 270 MB'), findsOneWidget);
      expect(
        find.text('Download a model before you send a message.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Download'));
      await tester.pump();
      expect(api.root, '/support/models/llm');
      api.running!.add(_progress(1000000, 2000000));
      await tester.pump();
      expect(find.text('Downloading and checking: 1 of 2 MB'), findsOneWidget);
      expect(
        tester
            .widget<LinearProgressIndicator>(
              find.byType(LinearProgressIndicator),
            )
            .value,
        0.5,
      );
      api.running!.add(
        TextModelEvent(
          kind: TextModelEventKind.done,
          bytes: BigInt.from(2000000),
          modelDir: '/support/models/llm/smollm2',
        ),
      );
      await tester.pumpAndSettle();
      expect(controller.settings.modelDir, '/support/models/llm/smollm2');
      expect(find.text('In use'), findsOneWidget);
      expect(
        find.text('Download a model before you send a message.'),
        findsNothing,
      );
    },
  );

  testWidgets('a failed SHA-256 check is shown and nothing is used', (
    tester,
  ) async {
    final (controller, store) = await pumpView(tester);
    await tester.tap(find.text('Download'));
    await tester.pump();
    api.running!.add(_progress(0, null));
    await tester.pump();
    expect(find.text('Downloading and checking: 0 of 270 MB'), findsOneWidget);
    api.running!.add(
      _failed(TextModelFailureKind.hashMismatch, 'sha256 00, the lock says ab'),
    );
    await tester.pumpAndSettle();
    expect(
      find.text(
        'The download failed its SHA-256 check and was deleted: '
        'sha256 00, the lock says ab',
      ),
      findsOneWidget,
    );
    expect(controller.settings.modelDir, isEmpty);
    expect(store.installed, isEmpty);
    expect(find.text('Download'), findsOneWidget);
  });

  testWidgets(
    'an unpacked model is used on load, and a running download can be cancelled',
    (tester) async {
      api
        ..catalog = const <TextModelEntry>[_smol, _tiny]
        ..installed = <String, String>{'smollm2.tar.xz': '/m/smollm2'};
      final (controller, _) = await pumpView(tester);
      expect(controller.settings.modelDir, '/m/smollm2');
      expect(find.text('tiny: size not known yet'), findsOneWidget);
      await tester.tap(find.text('Download'));
      await tester.pump();
      await tester.tap(find.text('Cancel download'));
      expect(api.cancels, 1);
      api.running!.add(_failed(TextModelFailureKind.cancelled, 'cancelled'));
      await tester.pumpAndSettle();
      expect(
        find.text('The download was cancelled; nothing was kept.'),
        findsOneWidget,
      );
      expect(controller.settings.modelDir, '/m/smollm2');
    },
  );

  testWidgets('a second unpacked model can be picked', (tester) async {
    api
      ..catalog = const <TextModelEntry>[_smol, _tiny]
      ..installed = <String, String>{
        'smollm2.tar.xz': '/m/smollm2',
        'tiny.tar.xz': '/m/tiny',
      };
    final (controller, _) = await pumpView(tester);
    await tester.tap(find.text('Use'));
    await tester.pumpAndSettle();
    expect(controller.settings.modelDir, '/m/tiny');
  });

  test('a stream error without a kind is kept as text', () async {
    final store = NativeModelStore(root: () async => '/r');
    addTearDown(store.dispose);
    await store.load();
    final result = store.download(_smol);
    expect(store.downloading, 'smollm2.tar.xz');
    // A second download waits for the first.
    expect(await store.download(_smol), isNull);
    api.running!.addError(AnyhowException('panic'));
    expect(await result, isNull);
    expect((store.error, store.downloading), ('panic', null));
    final again = store.download(_smol);
    await api.running!.close();
    expect(await again, isNull);
  });

  test('every failure kind has its sentence', () {
    final l10n = AppLocalizationsEn();
    String said(TextModelFailureKind kind) =>
        describeModelFailure(TextModelFailure(kind: kind, message: 'd'), l10n);
    expect(said(TextModelFailureKind.unreachable), 'The download failed: d');
    expect(said(TextModelFailureKind.httpStatus), 'The download failed: d');
    expect(said(TextModelFailureKind.truncated), 'The download failed: d');
    expect(
      said(TextModelFailureKind.archive),
      'The model archive was refused: d',
    );
    expect(
      said(TextModelFailureKind.storage),
      'The model could not be saved: d',
    );
    expect(
      said(TextModelFailureKind.unsupported),
      'This build cannot download models: d',
    );
    expect(
      said(TextModelFailureKind.lock),
      'This build cannot download models: d',
    );
    for (final kind in TextModelFailureKind.values) {
      expect(said(kind), isNotEmpty);
    }
  });
}
