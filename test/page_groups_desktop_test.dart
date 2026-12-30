// The desktop app over a stand-in for the Rust core: the assistant's modes and the Rust webcam's live page, each under one heading.
@TestOn('vm')
library;

import 'package:anthology/Pages/ErrorPage/error_page.dart';
import 'package:anthology/Widgets/CommandPalette/command_palette.dart';
import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/CommandPalette/app_commands.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/agent/agent_panel.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_page_frame.dart'
    show AiMode, aiModeShown;
import 'package:omni_accelerant/Pages/AiPlaygroundPage/dictation_controls.dart';
import 'package:omni_accelerant/Pages/StreamPage/stream_page.dart';
import 'package:omni_accelerant/app_target.dart';
import 'package:omni_accelerant/src/rust/api/text_models.dart';
import 'package:omni_accelerant/src/rust/frb_generated.dart';

import 'support/fake_detector_labels.dart';
import 'support/mounted_app.dart';

/// A core that could run a model here, with none downloaded, and a webcam session that only ends.
class _Core extends FakeDetectorLabelsApi {
  @override
  void crateApiWebcamStopWebcamInference() {}

  @override
  bool crateApiTextTextLocalAvailable() => true;

  @override
  List<TextModelEntry> crateApiTextModelsTextModelCatalog() =>
      const <TextModelEntry>[];
}

/// The assistant's switch on each desktop, spelled out: each word and the address it leads to.
const Map<TargetPlatform, Map<String, String>> _assistantModes =
    <TargetPlatform, Map<String, String>>{
      TargetPlatform.linux: <String, String>{
        'Chat': '/aiPlayground',
        'Agent': '/aiPlayground',
        'Files': '/aiPlayground',
      },
      TargetPlatform.windows: <String, String>{
        'Chat': '/aiPlayground',
        'Agent': '/aiPlayground',
        'Files': '/aiPlayground',
      },
    };

void main() {
  setUpAll(() => RustLib.initMock(api: _Core()));
  setUp(() {
    aiModeShown.value = AiMode.chat;
    // The live page asks the runner for its texture, the agent for the folder of the downloaded models.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      ..setMockMethodCallHandler(
        StreamPageState.channel,
        (call) async => call.method == 'create' ? 7 : null,
      )
      ..setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (_) async => '/no/models',
      );
  });
  tearDown(() => aiModeShown.value = AiMode.chat);

  for (final MapEntry(key: platform, value: assistant)
      in _assistantModes.entries) {
    final TargetPlatformVariant on = TargetPlatformVariant.only(platform);

    testWidgets('one tap leads to each assistant mode and back', (
      tester,
    ) async {
      final GoRouter router = await startApp(
        tester,
        AppTarget.desktop,
        at: '/aiPlayground',
      );
      void expectPage(String mode) {
        expect(addressOf(router), assistant[mode], reason: mode);
        expect(modesOffered(tester, 'aiMode'), assistant.keys, reason: mode);
        expect(chosenMode(tester, 'aiMode'), mode);
        expect(headingsOnScreen(tester), <String>['Assistant'], reason: mode);
        expect(
          markedEntry(tester, AppTarget.desktop),
          '/aiPlayground',
          reason: mode,
        );
        expect(
          find.byType(AgentIntro),
          mode == 'Agent' ? findsOneWidget : findsNothing,
          reason: mode,
        );
        // Files asks for a folder first and has no text field yet; Windows follows once speech is verified there.
        expect(
          find.byType(DictationButton),
          mode != 'Files' && platform == TargetPlatform.linux
              ? findsOneWidget
              : findsNothing,
          reason: mode,
        );
        expect(tester.takeException(), isNull, reason: mode);
      }

      expectPage('Chat');
      final List<String> modes = assistant.keys.toList();
      for (final String mode in <String>[
        ...modes.skip(1),
        ...modes.reversed.skip(1),
      ]) {
        await tapMode(tester, 'aiMode', mode);
        expectPage(mode);
      }
      await stopApp(tester);
    }, variant: on);

    testWidgets('the live page and the photo page keep one heading', (
      tester,
    ) async {
      final GoRouter router = await startApp(tester, AppTarget.desktop);
      expect(modesOffered(tester, 'cameraMode'), <String>['Live', 'Photo']);
      expect(headingsOnScreen(tester), <String>['Camera']);
      await tapMode(tester, 'cameraMode', 'Photo');
      expect(addressOf(router), '/imageDetection');
      expect(headingsOnScreen(tester), <String>['Camera']);
      await tapMode(tester, 'cameraMode', 'Live');
      expect(addressOf(router), '/stream');
      await stopApp(tester);
    }, variant: on);

    testWidgets('the palette has a command for each mode', (tester) async {
      final GoRouter router = await startApp(tester, AppTarget.desktop);
      List<PaletteCommand> offered() =>
          appCommands(tester.element(find.byType(CommandPalette)), router);
      final Map<String, String> modes = <String, String>{
        'Camera: Live': '/stream',
        'Camera: Photo': '/imageDetection',
        for (final MapEntry(:key, :value) in assistant.entries)
          'Assistant: $key': value,
      };
      expect(offered().map((c) => c.title).take(modes.length), modes.keys);
      for (final MapEntry(key: title, value: address) in modes.entries) {
        offered().singleWhere((c) => c.title == title).run();
        await settleApp(tester, const Duration(milliseconds: 50));
        expect(addressOf(router), address, reason: title);
        if (address == '/aiPlayground') {
          expect(
            title,
            endsWith(switch (aiModeShown.value) {
              AiMode.agent => 'Agent',
              AiMode.files => 'Files',
              _ => 'Chat',
            }),
          );
        }
      }
      expectOneCommandEach(offered());
      for (final String word in <String>['speech', 'sprache', 'dictation']) {
        expect(
          filterCommands(offered(), word).map((c) => c.title),
          platform == TargetPlatform.linux
              ? contains('Assistant: Chat')
              : isNot(contains('Assistant: Chat')),
          reason: word,
        );
      }
      await stopApp(tester);
    }, variant: on);
  }

  final TargetPlatformVariant linux = TargetPlatformVariant.only(
    TargetPlatform.linux,
  );

  for (final Size window in const <Size>[
    Size(360, 800),
    Size(1100, 900),
    Size(1600, 900),
  ]) {
    testWidgets(
      'the former address of dictation opens the assistant at ${window.width.toInt()} px, first or later',
      (tester) async {
        final GoRouter router = await startApp(
          tester,
          AppTarget.desktop,
          size: window,
          at: '/speechToText',
        );
        for (final (String? go, String marked) in <(String?, String)>[
          (null, '/aiPlayground'),
          ('/aboutMe', '/aboutMe'),
          ('/speechToText', '/aiPlayground'),
        ]) {
          if (go != null) {
            router.go(go);
            await settleApp(tester, const Duration(milliseconds: 50));
          }
          expect(addressOf(router), marked);
          expect(markedEntry(tester, AppTarget.desktop), marked, reason: go);
          expect(find.byType(ErrorPage), findsNothing);
        }
        await stopApp(tester);
      },
      variant: linux,
    );
  }

  for (final (String name, Locale locale, String heading, List<String> modes)
      in const <(String, Locale, String, List<String>)>[
        (
          'German',
          Locale('de'),
          'Assistent',
          <String>['Chat', 'Agent', 'Dateien'],
        ),
        (
          'French',
          Locale('fr'),
          'Assistant',
          <String>['Discussion', 'Agent', 'Fichiers'],
        ),
      ]) {
    testWidgets(
      'a $name phone-sized window keeps each of three assistant modes on one line',
      (tester) async {
        await startApp(
          tester,
          AppTarget.desktop,
          size: const Size(360, 800),
          at: '/aiPlayground',
          locale: locale,
        );
        expect(headingsOnScreen(tester), <String>[heading]);
        expect(modesOffered(tester, 'aiMode'), modes);
        expectWordsOnOneLine(tester, 'aiMode');
        expect(tester.takeException(), isNull);
        await stopApp(tester);
      },
      variant: linux,
    );
  }
}
