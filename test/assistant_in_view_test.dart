// The assistant's text field and its button stand above the footer without scrolling, in each window, language and text size.
@TestOn('vm')
library;

import 'package:anthology/Layout/ResponsiveDesign/single_page.dart';
import 'package:anthology/Pages/Footer/footer.dart';
import 'package:anthology/Widgets/Chat/chat_input.dart';
import 'package:anthology/Widgets/Status/status_widgets.dart';
import 'package:anthology/Widgets/page_stage.dart';
import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/action_notice.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_page_frame.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/answer_source.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/files/folder_list.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/files/job_card.dart';
import 'package:omni_accelerant/app_target.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/rust/api/knowledge.dart';
import 'package:omni_accelerant/src/rust/frb_generated.dart';

import 'support/fake_desktop_core.dart';
import 'support/fake_knowledge.dart';
import 'support/files_page.dart';
import 'support/mounted_app.dart';

const List<Size> _desktops = <Size>[
  Size(1280, 1000),
  Size(1280, 720),
  // What Windows leaves of the 1280 x 720 that the app opens with.
  Size(1264, 681),
  Size(1366, 768),
  Size(1920, 1080),
];
const List<Size> _phones = <Size>[Size(390, 844), Size(360, 640)];
const List<double> _scales = <double>[1, 1.3];

/// Whether the field and its button are in view. Where they are not, the card has its least height and the page scrolls.
bool _inView(WidgetTester tester, String here) {
  expect(tester.takeException(), isNull, reason: here);
  final Rect view = tester.getRect(find.byType(SinglePage));
  final Rect card = tester.getRect(find.byType(ConversationCard));
  final double left = view.bottom - 16 - card.top;
  expect(
    card.height,
    left.clamp(PageStage.least, PageStage.most),
    reason: here,
  );
  expect(tester.getRect(find.byType(ChatInput)).bottom, card.bottom);
  return card.bottom <= view.bottom;
}

String _name(Size size, double scale) =>
    '${size.width.toInt()} x ${size.height.toInt()}, text x$scale';

/// The windows in which the app of [target] shows its field only after scrolling.
Future<List<String>> _tooLow(
  WidgetTester tester,
  AppTarget target,
  Locale language,
  List<Size> windows, {
  double keyboard = 0,
}) async {
  await startApp(
    tester,
    target,
    size: windows.first,
    locale: language,
    at: aiPlaygroundRoute,
  );
  tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
  final List<String> low = <String>[];
  for (final AiMode mode in <AiMode>[AiMode.chat, AiMode.agent]) {
    aiModeShown.value = mode;
    for (final Brightness brightness in Brightness.values) {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      for (final Size size in windows) {
        tester.view.physicalSize = size;
        for (final double scale in _scales) {
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          await settleApp(tester, const Duration(milliseconds: 10));
          final String here = '${mode.name}, ${_name(size, scale)}';
          if (!_inView(tester, '$here, ${brightness.name}')) low.add(here);
        }
      }
    }
  }
  await stopApp(tester);
  return low;
}

FilesPage _reading(WidgetTester tester) => FilesPage(
  tester,
  FakeKnowledge(begun: true, holds: <KnowledgeSource>[readFolder(waiting: 20)]),
);

void main() {
  setUpAll(() => RustLib.initMock(api: FakeDesktopCore()));
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => '/no/models',
        );
  });
  tearDown(() => aiModeShown.value = AiMode.chat);

  for (final Locale language in AppLocalizations.supportedLocales) {
    testWidgets('chat and agent on a desktop, $language', (tester) async {
      expect(
        await _tooLow(tester, AppTarget.desktop, language, _desktops),
        isEmpty,
      );
    }, variant: TargetPlatformVariant.only(TargetPlatform.linux));

    testWidgets('chat and agent on a phone, $language', (tester) async {
      expect(
        await _tooLow(tester, AppTarget.mobile, language, _phones),
        isEmpty,
      );
    }, variant: TargetPlatformVariant.only(TargetPlatform.android));

    testWidgets('chat and agent over a phone\'s keyboard, $language', (
      tester,
    ) async {
      final List<String> low = await _tooLow(
        tester,
        AppTarget.mobile,
        language,
        _phones,
        keyboard: 300,
      );
      // The French switch needs a second line there; the page then scrolls to what is typed.
      expect(low.toSet(), <String>{
        if (language.languageCode == 'fr') ...<String>{
          'chat, 360 x 640, text x1.3',
          'agent, 360 x 640, text x1.3',
        },
      });
    }, variant: TargetPlatformVariant.only(TargetPlatform.android));

    testWidgets('the files, their reading and a notice, $language', (
      tester,
    ) async {
      final Set<String> low = <String>{};
      for (final Brightness brightness in Brightness.values) {
        for (final Size size in _desktops) {
          for (final double scale in _scales) {
            tester.platformDispatcher.textScaleFactorTestValue = scale;
            final FilesPage page = _reading(tester);
            await page.open(
              size: size,
              locale: language,
              brightness: brightness,
              bars: true,
            );
            void look(String state, int notices, int cards) {
              final String here = '$state, ${_name(size, scale)}';
              expect(find.byType(ActionNotice), findsNWidgets(notices));
              expect(find.byType(JobCard), findsNWidgets(cards));
              if (!_inView(tester, here)) low.add(here);
            }

            page.index.tell(handled: 5, total: 20);
            await page.settle();
            look('reading', 0, 1);
            page.index.tell(handled: 5, total: 20, missing: <int>[1]);
            await page.settle();
            look('reading, folder away', 1, 1);
            await tester.runAsync(
              () => page.index.end(
                state: KnowledgeJobState.failed,
                failure: refusal(KnowledgeFailureKind.diskFull),
                holds: <KnowledgeSource>[readFolder(waiting: 1)],
              ),
            );
            await page.settle();
            look('disk full', 1, 0);
            await page.reader.goOn();
            await tester.runAsync(
              () => page.index.end(
                holds: <KnowledgeSource>[
                  folder(approved: true, counts: everyCount(read: true)),
                ],
              ),
            );
            await page.settle();
            expect(find.byType(LeftOutTile), findsOneWidget);
            look('read, but for some files', 0, 0);
          }
        }
      }
      tester.platformDispatcher.clearAllTestValues();
      // What stands above the card leaves less than its least height: in larger text, and in French two cards at once.
      expect(low, <String>{
        'reading, folder away, 1264 x 681, text x1.3',
        'reading, folder away, 1280 x 720, text x1.3',
        if (language.languageCode != 'en') ...<String>{
          'reading, 1264 x 681, text x1.3',
          'reading, folder away, 1366 x 768, text x1.3',
        },
        if (language.languageCode == 'fr') ...<String>{
          'reading, folder away, 1264 x 681, text x1.0',
          'reading, folder away, 1280 x 720, text x1.0',
        },
      });
    }, variant: TargetPlatformVariant.only(TargetPlatform.linux));
  }

  for (final Locale language in AppLocalizations.supportedLocales) {
    testWidgets('a counted folder shows its buttons, $language', (
      tester,
    ) async {
      for (final Size size in _desktops) {
        for (final double scale in _scales) {
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          final FilesPage page = FilesPage(
            tester,
            FakeKnowledge(
              begun: true,
              holds: <KnowledgeSource>[
                folder(crowded: <String>['Manuals'], counts: everyCount()),
              ],
            )..free = 2000000,
          );
          await page.open(size: size, locale: language, bars: true);
          final String here = _name(size, scale);
          final Rect view = tester.getRect(find.byType(SinglePage));
          final Rect button = tester.getRect(
            find.byKey(const ValueKey<String>('filesRead')),
          );
          final Rect warning = tester.getRect(find.byType(StatusNotice));
          expect(button.bottom, lessThanOrEqualTo(view.bottom), reason: here);
          expect(warning.bottom, lessThan(button.top), reason: here);
        }
      }
      tester.platformDispatcher.clearAllTestValues();
    }, variant: TargetPlatformVariant.only(TargetPlatform.linux));
  }

  testWidgets('a French footer of two lines takes its height from the card', (
    tester,
  ) async {
    final Map<String, double> cards = <String, double>{};
    final Map<String, double> bars = <String, double>{};
    for (final String language in <String>['de', 'fr']) {
      await _reading(tester).open(
        locale: Locale(language),
        size: const Size(1280, 1000),
        bars: true,
      );
      cards[language] = tester.getSize(find.byType(ConversationCard)).height;
      bars[language] = tester.getSize(find.byType(Footer)).height;
    }
    expect(bars['fr'], greaterThan(bars['de']! + 30));
    expect(cards['fr']! + bars['fr']!, cards['de']! + bars['de']!);
  }, variant: TargetPlatformVariant.only(TargetPlatform.linux));

  testWidgets('a notice that comes and goes leaves the field to who types', (
    tester,
  ) async {
    final FilesPage page = _reading(tester);
    await page.open(
      size: const Size(1280, 1000),
      locale: const Locale('fr'),
      bars: true,
    );
    page.index.tell(handled: 5, total: 20);
    await page.settle();
    await tester.enterText(page.field, 'Quand se termine');
    final Finder typed = find.descendant(
      of: page.field,
      matching: find.byType(EditableText),
    );
    final EditableTextState field = tester.state(typed);
    void expectStill(String here) {
      expect(tester.state(typed), same(field), reason: here);
      expect(field.widget.focusNode.hasPrimaryFocus, isTrue, reason: here);
      expect(tester.testTextInput.isVisible, isTrue, reason: here);
      expect(field.textEditingValue.text, 'Quand se termine', reason: here);
      expect(_inView(tester, here), isTrue, reason: here);
    }

    page.index.tell(handled: 5, total: 20, missing: <int>[1]);
    await page.settle();
    expect(find.byType(ActionNotice), findsOneWidget);
    expectStill('a folder is away');
    page.index.tell(handled: 6, total: 20);
    await page.settle();
    expect(find.byType(ActionNotice), findsNothing);
    expectStill('the folder is back');
    // The card above goes and the button below comes in one frame.
    await tester.runAsync(() async {
      await page.index.end(holds: <KnowledgeSource>[readFolder()]);
      page.mode.chat.ask('Combien ?', answerSource(modelHere).source);
    });
    await page.settle();
    expect(find.byType(JobCard), findsNothing);
    expect(find.byIcon(Icons.restart_alt), findsOneWidget);
    expectStill('all is read, and a question runs');
  }, variant: TargetPlatformVariant.only(TargetPlatform.linux));
}
