// The microphone in the text field of the chat, the agent and the files: what a person sees, hears and can do.
@TestOn('vm')
library;

import 'dart:async';

import 'package:anthology_test_support/app_contracts.dart' show appGuidelines;
import 'package:flutter/semantics.dart' show SemanticsNode;
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_page_frame.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/dictation_controls.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/playground_settings.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/l10n/app_localizations_en.dart';
import 'package:omni_accelerant/src/rust/api/knowledge.dart'
    show KnowledgeSource;
import 'package:omni_accelerant/src/rust/api/text_models.dart';
import 'package:omni_accelerant/src/speech/dictation.dart';
import 'package:omni_accelerant/src/speech/speech_clip.dart';

import 'support/fake_knowledge.dart';
import 'support/fake_speech.dart';
import 'support/files_page.dart';

final AppLocalizationsEn _en = AppLocalizationsEn();
final Finder _microphone = find.byKey(const ValueKey<String>('dictation'));

FilesPage _page(WidgetTester tester, FakeSpeech speech, {bool read = true}) =>
    FilesPage(
      tester,
      FakeKnowledge(
        begun: true,
        holds: <KnowledgeSource>[if (read) readFolder()],
      ),
      speech: speech,
    );

String _words(FilesPage page) =>
    page.tester.widget<TextField>(page.field).controller!.text;

/// How the page comes into a state, and the sentence that stands there then.
final Map<
  DictationState,
  (Future<void> Function(FilesPage), String Function(AppLocalizations))
>
_ways =
    <
      DictationState,
      (Future<void> Function(FilesPage), String Function(AppLocalizations))
    >{
      DictationState.listening: (_press, (l10n) => l10n.dictationListening),
      DictationState.writing: (
        (page) async {
          page.speech!.writeWaits = Completer<void>();
          await _press(page);
          await _press(page);
        },
        (l10n) => l10n.dictationWriting,
      ),
      DictationState.modelMissing: (
        (page) async {
          page.speech!.installed = false;
          await _press(page);
        },
        (l10n) => l10n.dictationModel(293),
      ),
      DictationState.modelReady: (
        (page) async {
          await _fetching(page);
          page.speech!.done();
          await page.settle();
        },
        (l10n) => l10n.dictationReady,
      ),
      DictationState.modelFailed: (
        (page) async {
          await _fetching(page);
          page.speech!.downloadFails(TextModelFailureKind.unreachable);
          await page.settle();
        },
        (l10n) => l10n.aiModelFailedNetwork,
      ),
      DictationState.nothingHeard: (
        (page) async {
          page.speech!.words = '';
          await _press(page);
          await _press(page);
        },
        (l10n) => l10n.dictationNothing,
      ),
      DictationState.noMicrophone: (
        (page) => _refused(page, 'No input device.'),
        (l10n) => l10n.dictationNoMicrophone,
      ),
      DictationState.notAllowed: (
        (page) async {
          page.speech!.allowed = false;
          await _press(page);
        },
        (l10n) => l10n.dictationNotAllowed,
      ),
      DictationState.noProgram: (
        (page) => _refused(page, 'Cannot run parecord: No such file'),
        (l10n) => l10n.dictationNoProgram,
      ),
      DictationState.failed: (
        (page) => _refused(page, 'ffmpeg exited (1): No space left on device'),
        (l10n) => l10n.dictationFailed,
      ),
    };

Future<void> _press(FilesPage page) => page.tap(_microphone);

Future<void> _refused(FilesPage page, String words) async {
  page.speech!.refusal = SpeechClipFailure.of(words);
  await _press(page);
}

Future<void> _fetching(FilesPage page) async {
  page.speech!.installed = false;
  await _press(page);
  page.dictation!.fetchModel();
  page.speech!.progress(123000000);
  await page.settle();
}

void main() {
  for (final AiMode mode in AiMode.values) {
    testWidgets('${mode.name}: spoken words stand in the field, and wait', (
      tester,
    ) async {
      final FakeSpeech speech = FakeSpeech();
      final FilesPage page = _page(tester, speech);
      await page.open(shown: mode);
      bool sent() =>
          page.chat.messages.isNotEmpty ||
          page.agent.session != null ||
          page.mode.chat.answers.isNotEmpty;

      await _press(page);
      expect(find.text(_en.dictationListening), findsOneWidget);
      expect(find.byTooltip(_en.dictationStop), findsOneWidget);
      await _press(page);
      expect(_words(page), 'Wann endet mein Vertrag?');
      expect(find.text(_en.dictationListening), findsNothing);
      expect(find.byTooltip(_en.dictationSpeak), findsOneWidget);
      expect(page.draft.focus.hasFocus, isTrue);
      expect(sent(), isFalse, reason: 'only the person sends');

      await tester.enterText(page.field, 'Wann endet mein Mietvertrag?');
      expect(sent(), isFalse);
    });
  }

  testWidgets('the words come along to another mode', (tester) async {
    final FilesPage page = _page(tester, FakeSpeech());
    await page.open(shown: AiMode.chat);
    await _press(page);
    await _press(page);
    for (final String mode in <String>['Agent', 'Files', 'Chat']) {
      await page.tapText(mode);
      expect(_words(page), 'Wann endet mein Vertrag?', reason: mode);
    }
  });

  testWidgets('a build without speech has no microphone, but keeps the words', (
    tester,
  ) async {
    final FilesPage page = FilesPage(
      tester,
      FakeKnowledge(begun: true, holds: <KnowledgeSource>[readFolder()]),
    );
    await page.open(shown: AiMode.chat);
    expect(_microphone, findsNothing);
    await tester.enterText(page.field, 'typed');
    await page.tapText('Files');
    expect(_microphone, findsNothing);
    expect(_words(page), 'typed');
  });

  testWidgets('it writes without anybody who could answer', (tester) async {
    final FilesPage page = _page(tester, FakeSpeech());
    await page.open(shown: AiMode.chat, settings: const PlaygroundSettings());
    expect(tester.widget<TextField>(page.field).enabled, isFalse);
    await _press(page);
    await _press(page);
    expect(_words(page), 'Wann endet mein Vertrag?');
    expect(tester.widget<TextField>(page.field).enabled, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await page.settle();
    expect(page.chat.messages, isEmpty);
    expect(_words(page), 'Wann endet mein Vertrag?');
  });

  testWidgets('the model comes after a yes, with its size and its progress', (
    tester,
  ) async {
    final FakeSpeech speech = FakeSpeech(installed: false);
    final FilesPage page = _page(tester, speech);
    await page.open(shown: AiMode.chat);
    await _press(page);
    expect(find.text(_en.dictationModel(293)), findsOneWidget);
    expect(speech.log, isEmpty, reason: 'nothing is fetched unasked');
    await page.tapText(_en.dictationNotNow);
    expect(find.text(_en.dictationModel(293)), findsNothing);

    await _press(page);
    await page.tapText('Download');
    speech.progress(123000000);
    await page.settle();
    expect(find.textContaining('123'), findsOneWidget);
    expect(find.byTooltip(_en.aiModelComing), findsOneWidget);
    await page.tapText('Cancel download');
    expect(find.text(_en.dictationModel(293)), findsOneWidget);

    await page.tapText('Download');
    speech.done();
    await page.settle();
    expect(find.text(_en.dictationReady), findsOneWidget);
    expect(speech.log, isNot(contains('start')));
  });

  group('nothing listens unseen:', () {
    testWidgets('another mode with a text field goes on listening', (
      tester,
    ) async {
      final FakeSpeech speech = FakeSpeech();
      final FilesPage page = _page(tester, speech);
      await page.open(shown: AiMode.chat);
      await _press(page);
      await page.tapText('Agent');
      expect(speech.log, <String>['start']);
      expect(find.text(_en.dictationListening), findsOneWidget);
      await _press(page);
      expect(_words(page), 'Wann endet mein Vertrag?');
    });

    testWidgets('a mode without one ends the take and keeps the words', (
      tester,
    ) async {
      final FakeSpeech speech = FakeSpeech();
      final FilesPage page = _page(tester, speech, read: false);
      await page.open(shown: AiMode.chat);
      await _press(page);
      await page.tapText('Files');
      expect(_microphone, findsNothing);
      expect(speech.log, contains('stop'));
      await page.tapText('Chat');
      expect(_words(page), 'Wann endet mein Vertrag?');
    });

    testWidgets('another page of the app does it, too', (tester) async {
      final FakeSpeech speech = FakeSpeech();
      final FilesPage page = _page(tester, speech);
      await page.open(shown: AiMode.chat);
      await _press(page);
      page.onScreen.value = false;
      await page.settle();
      expect(speech.log, contains('stop'));
      page.onScreen.value = true;
      await page.settle();
      expect(_words(page), 'Wann endet mein Vertrag?');
    });
  });

  testWidgets('the keyboard starts and ends it on the same button', (
    tester,
  ) async {
    final FakeSpeech speech = FakeSpeech()..startWaits = Completer<void>();
    final FilesPage page = _page(tester, speech);
    await page.open(shown: AiMode.chat);
    Focus.of(tester.element(find.byIcon(Icons.mic_none))).requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await page.settle();
    speech.startWaits!.complete();
    await page.settle();
    expect(speech.log, <String>['start']);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await page.settle();
    expect(_words(page), 'Wann endet mein Vertrag?');
  });

  test('each sentence above the field is looked at here', () {
    expect(
      _ways.keys.toSet().union(<DictationState>{DictationState.modelComing}),
      <DictationState>{
        for (final DictationState state in DictationState.values)
          if (state.tells) state,
      },
    );
  });

  for (final MapEntry(key: state, value: (happens, says)) in _ways.entries) {
    testWidgets('a screen reader hears it: ${state.name}', (tester) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      final FilesPage page = _page(tester, FakeSpeech());
      await page.open(shown: AiMode.chat);
      await happens(page);
      expect(page.dictation!.state, state);
      final SemanticsNode told = tester.getSemantics(find.text(says(_en)).last);
      expect(told.flagsCollection.isLiveRegion, isTrue);
      expect(told.label, contains(says(_en)));
      expect(
        tester.getSemantics(_microphone),
        isSemantics(
          isButton: true,
          hasTapAction: true,
          tooltip: switch (state) {
            DictationState.listening => _en.dictationStop,
            DictationState.writing => _en.dictationWriting,
            _ => _en.dictationSpeak,
          },
        ),
      );
      semantics.dispose();
    });
  }

  for (final (Size size, double scale) in const <(Size, double)>[
    (Size(360, 2400), 1),
    (Size(360, 4000), 2),
    (Size(1280, 2400), 1),
  ]) {
    for (final MapEntry(key: state, value: (happens, says))
        in <
              DictationState,
              (
                Future<void> Function(FilesPage),
                String Function(AppLocalizations)?,
              )
            >{..._ways, DictationState.modelComing: (_fetching, null)}
            .entries) {
      testWidgets('${state.name} at ${size.width.toInt()} px, text x$scale', (
        tester,
      ) async {
        final SemanticsHandle semantics = tester.ensureSemantics();
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        for (final Brightness brightness in Brightness.values) {
          for (final Locale language in AppLocalizations.supportedLocales) {
            final String here = '$language, ${brightness.name}';
            final FilesPage page = _page(tester, FakeSpeech());
            await page.open(
              size: size,
              locale: language,
              brightness: brightness,
              shown: AiMode.chat,
            );
            await happens(page);
            expect(page.dictation!.state, state, reason: here);
            expect(tester.takeException(), isNull, reason: here);
            if (says != null) {
              final AppLocalizations l10n = lookupAppLocalizations(language);
              expect(find.text(says(l10n)), findsWidgets, reason: here);
            }
            for (final AccessibilityGuideline rule in appGuidelines) {
              await expectLater(tester, meetsGuideline(rule), reason: here);
            }
            await tester.pumpWidget(const SizedBox());
          }
        }
        semantics.dispose();
      });
    }
  }

  testWidgets('a page that ends takes its microphone along', (tester) async {
    final FakeSpeech speech = FakeSpeech();
    final FilesPage page = _page(tester, speech);
    await page.open(shown: AiMode.chat);
    await _press(page);
    page.dictation!.dispose();
    await tester.pumpWidget(const SizedBox());
    await page.settle();
    expect(find.byType(DictationButton), findsNothing);
    expect(speech.log, <String>['start', 'cancel', 'dispose']);
    page.gone = true;
  });
}
