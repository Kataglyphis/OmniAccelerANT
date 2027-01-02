import 'package:anthology/Media/Files/file_actions.dart';
import 'package:anthology/Pages/Footer/default_footer_pages.dart';
import 'package:anthology/Pages/Footer/footer.dart';
import 'package:anthology/Testing/real_fonts.dart';
import 'package:anthology/Theme/kataglyphis_theme.dart';
import 'package:anthology/Widgets/Chat/chat_input.dart';
import 'package:anthology/app_attributes.dart';
import 'package:anthology/app_shell.dart' show kAppShellFontFamily;
import 'package:anthology/constants.dart';
import 'package:anthology/kataglyphis_profile.dart';
import 'package:anthology/l10n/anthology_localizations.dart';
import 'package:anthology/material_compatibility.dart';
import 'package:anthology/settings_loader.dart';
import 'package:anthology/user_settings.dart';
import 'package:anthology_test_support/fake_file_actions.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/agent/agent_panel.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_page_frame.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_playground_controller.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_playground_page.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/browser_text_model.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/files/files_panel.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/native_model_store.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/playground_settings.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/text_client.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_controller.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_memory.dart';
import 'package:omni_accelerant/src/rust/api/knowledge.dart';
import 'package:omni_accelerant/src/rust/api/text.dart';
import 'package:omni_accelerant/src/speech/dictation.dart';

import 'fake_knowledge.dart';
import 'fake_speech.dart';
import 'image_page_app.dart';
import 'no_agent_acts.dart';

class _Client implements TextClient {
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

/// A model on this device, chosen in the chat before.
const PlaygroundSettings modelHere = PlaygroundSettings(
  kind: PlaygroundSourceKind.local,
  modelDir: '/models/qwen3_0_6b-cpu',
);

/// The assistant with its Files mode open, over [index], with a microphone where there is a [speech], and with a model of
/// the app's own for the search by meaning and for scanned pages where there is a [meaning] and a [scans]; a [reader] is one
/// from a page before.
class FilesPage {
  FilesPage(
    this.tester,
    this.index, {
    FakeTextStore? kept,
    this.speech,
    NativeModelStore? meaning,
    NativeModelStore? scans,
    KnowledgeController? reader,
  }) : reader =
           reader ??
           KnowledgeController(
             client: index,
             memory: KnowledgeMemoryStore(kept ?? FakeTextStore()),
             meaningStore: meaning,
             scanStore: scans,
             now: () => DateTime(2026, 12, 30, 12),
           );

  final WidgetTester tester;
  final FakeKnowledge index;
  final FakeSpeech? speech;
  final ChatDraft draft = ChatDraft();
  late final Dictation? dictation = speech?.over(draft);

  /// False while another page of the app is shown.
  final ValueNotifier<bool> onScreen = ValueNotifier<bool>(true);

  /// Whether the test ended [dictation] itself.
  bool gone = false;
  final AgentModeController agent = AgentModeController(actHost: NoAgentActs());
  final KnowledgeController reader;
  final FakeFileActions actions = FakeFileActions();
  late final FilesMode mode = FilesMode(reader);
  late final AiPlaygroundController chat = AiPlaygroundController(
    client: _Client(),
  );

  /// Opens the page alone, or between the [bars] of a wide window.
  Future<void> open({
    Size size = const Size(1000, 1600),
    Locale locale = const Locale('en'),
    Brightness brightness = Brightness.light,
    PlaygroundSettings settings = modelHere,
    NativeModelStore? models,
    AiMode shown = AiMode.files,
    bool bars = false,
  }) async {
    await tester.runAsync(loadAnthologyFonts);
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    aiModeShown.value = shown;
    addTearDown(() {
      if (!gone) dictation?.dispose();
      draft.dispose();
      agent.dispose();
      tester.view.reset();
      aiModeShown.value = AiMode.chat;
      mode.dispose();
      chat.dispose();
    });
    chat.updateSettings(settings);
    final AppAttributes attributes = pageAttributes();
    // The owner's links share the footer's line with the legal pages.
    final UserSettings? links = bars
        ? await tester.runAsync(
            () => SettingsLoader().load(profilePath, parseKataglyphisProfile),
          )
        : null;
    final Footer footer = Footer(
      footerPagesConfigs: defaultFooterPageConfigs(),
      userSettings: links ?? attributes.userSettings,
      footerConfig: attributes.footerConfig,
    );
    // A page before this one in the same test would hand its state on.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      FileActionsScope(
        actions: actions,
        child: MaterialApp(
          locale: locale,
          theme: kataglyphisTheme(
            brightness,
            ColorSeed.baseColor.color,
            kAppShellFontFamily,
          ),
          builder: anthologyMaterialBuilder,
          localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
            AppLocalizations.delegate,
            ...anthologyLocalizationsDelegates,
            AnthologyLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          // ANThology's Home puts every page into one, which gives each text another box around it.
          home: SelectionArea(
            child: Scaffold(
              appBar: bars ? AppBar() : null,
              bottomNavigationBar: bars ? footer : null,
              body: ValueListenableBuilder<bool>(
                valueListenable: onScreen,
                builder: (_, bool shown, Widget? child) =>
                    TickerMode(enabled: shown, child: child!),
                child: AiPageFrame(
                  appAttributes: attributes,
                  footer: footer,
                  children: <Widget>[
                    AiPlaygroundView(
                      controller: chat,
                      models: models,
                      files: mode,
                      agent: speech == null ? null : agent,
                      draft: draft,
                      dictation: dictation,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await settle();
  }

  /// The bars of a running job never stand still, so nothing may wait for that.
  Future<void> settle() async {
    for (int i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> tap(Finder what) async {
    await tester.ensureVisible(what);
    await tester.pump();
    await tester.tap(what);
    await settle();
  }

  Future<void> tapText(String words) => tap(find.text(words));

  /// The field a question is typed into.
  Finder get field => find.descendant(
    of: find.byType(ChatInput),
    matching: find.byType(TextField),
  );

  /// The core says [events] about the last question; the last one of an answer ends it.
  Future<void> say(List<KnowledgeEvent> events) async {
    events.forEach(index.answer!.add);
    if (events.last.kind != KnowledgeEventKind.piece &&
        events.last.kind != KnowledgeEventKind.sources) {
      await tester.runAsync(() => index.answer!.close());
    }
    await settle();
  }

  /// Types [question] into the message field and sends it with Enter.
  Future<void> ask(String question) async {
    await tester.ensureVisible(field);
    await tester.enterText(field, question);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await settle();
  }
}
