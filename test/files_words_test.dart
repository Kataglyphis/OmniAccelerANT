// The words of the Files mode: every state and refusal of the core has some, and none needs a dictionary.
@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:omni_accelerant/Pages/AiPlaygroundPage/files/files_words.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/text_failure.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/l10n/app_localizations_de.dart';
import 'package:omni_accelerant/l10n/app_localizations_en.dart';
import 'package:omni_accelerant/l10n/app_localizations_fr.dart';
import 'package:omni_accelerant/src/rust/api/knowledge.dart';
import 'package:omni_accelerant/src/rust/api/text.dart';

import 'support/fake_knowledge.dart';

void main() {
  final Map<String, AppLocalizations> languages = <String, AppLocalizations>{
    'de': AppLocalizationsDe(),
    'en': AppLocalizationsEn(),
    'fr': AppLocalizationsFr(),
  };

  for (final MapEntry(key: language, value: l10n) in languages.entries) {
    test('$language: every refusal is a sentence of its own', () {
      final Map<KnowledgeFailureKind, String> said =
          <KnowledgeFailureKind, String>{
            for (final KnowledgeFailureKind kind in KnowledgeFailureKind.values)
              kind: describeKnowledgeFailure(
                refusal(kind, source: 1),
                l10n,
                sources: <KnowledgeSource>[folder()],
              ),
          };
      for (final MapEntry(key: kind, value: words) in said.entries) {
        expect(words, endsWith('.'), reason: kind.name);
      }
      // Without a kind of its own the model's failure is as little to be helped as a fault or a missing first call.
      expect(said.values.toSet(), hasLength(said.length - 2));
      // One sentence for three cases: the same folder, one in it and one around it.
      expect(
        said[KnowledgeFailureKind.sourceOverlaps],
        allOf(
          contains('Papers'),
          contains(
            RegExp('derselbe, liegt darin|the same, lies in it|le même, se'),
          ),
        ),
      );
      expect(
        describeKnowledgeFailure(
          const KnowledgeFailure(
            kind: KnowledgeFailureKind.model,
            text: TextFailureKind.endpointUnreachable,
          ),
          l10n,
        ),
        describeTextFailure(TextFailureKind.endpointUnreachable, l10n),
      );
    });

    test(
      '$language: every kind of file and every reason has its own words',
      () {
        expect(<String>{
          for (final KnowledgeFileKind kind in KnowledgeFileKind.values)
            fileKindWords(kind, l10n),
        }, hasLength(KnowledgeFileKind.values.length));
        expect(<String>{
          for (final KnowledgeUnreadReason reason
              in KnowledgeUnreadReason.values)
            unreadWords(reason, l10n),
        }, hasLength(KnowledgeUnreadReason.values.length));
        // A file that was read is among the unread ones only by a mistake of the core.
        expect(<String>{
          for (final KnowledgeFileState state in KnowledgeFileState.values)
            unreadStateWords(state, l10n),
        }, hasLength(KnowledgeFileState.values.length - 1));
      },
    );

    test('$language: every step says what it did, where and with how much', () {
      final Map<KnowledgeStepKind, String> said = <KnowledgeStepKind, String>{
        for (final KnowledgeStepKind kind in KnowledgeStepKind.values)
          kind: stepWords(
            step(kind, about: 'rent 2023', files: 1234, place: 2),
            l10n,
          ),
      };
      expect(said.values.toSet(), hasLength(said.length));
      final String many = NumberFormat.decimalPattern(language).format(1234);
      for (final MapEntry(key: kind, value: words) in said.entries) {
        final bool readsOn = kind == KnowledgeStepKind.readOn;
        expect(words.endsWith('rent 2023'), !readsOn, reason: kind.name);
        expect(
          words.contains(many),
          !readsOn &&
              kind != KnowledgeStepKind.search &&
              // The answer begins with that number.
              kind != KnowledgeStepKind.count,
          reason: kind.name,
        );
        expect(
          stepWords(step(kind, files: 1), l10n),
          isNot(contains(':')),
          reason: 'nothing it looked for',
        );
      }
      expect(said[KnowledgeStepKind.readOn], contains(' 2'));
      expect(
        stepsWords(<KnowledgeStep>[
          step(KnowledgeStepKind.count, files: 5),
        ], l10n),
        isEmpty,
        reason: 'the answer says it all',
      );
      expect(
        stepsWords(<KnowledgeStep>[
          step(KnowledgeStepKind.search, about: 'rent'),
          step(KnowledgeStepKind.readOn, place: 2),
        ], l10n),
        contains('rent · '),
      );
    });

    test('$language: an answer that is taken back has its reason', () {
      final Set<String?> said = <String?>{
        for (final KnowledgeUnsureReason reason in KnowledgeUnsureReason.values)
          doubtWords(reason, l10n),
      };
      expect(said, hasLength(KnowledgeUnsureReason.values.length));
      // There the words of the model stay.
      expect(doubtWords(KnowledgeUnsureReason.saysSo, l10n), isNull);
      expect(said.nonNulls, everyElement(endsWith('.')));
      // The core checks the passages a model read, and no whole file.
      expect(
        doubtWords(KnowledgeUnsureReason.notInSources, l10n),
        isNot(matches(RegExp('datei|file|fichier', caseSensitive: false))),
      );
    });

    test('$language: nobody has to know an index, a token or an embedding', () {
      final Map<String, Object?> texts = jsonDecode(
        File('lib/l10n/app_$language.arb').readAsStringSync(),
      ) as Map<String, Object?>;
      final RegExp jargon = RegExp(
        r'\b(index\w*|token\w*|embedding\w*|vektor\w*|vector\w*|server\w*|bridge|ocr|chunk\w*)\b',
        caseSensitive: false,
      );
      expect(<String>[
        for (final MapEntry(:key, :value) in texts.entries)
          if (key.startsWith('files') && jargon.hasMatch('$value'))
            '$key: $value',
      ], isEmpty);
    });
  }

  test('a name leaves the words beside it alone', () {
    expect(nameWords('Bill #2 100%.pdf'), 'Bill #2 100%.pdf');
    expect(nameWords('one\r\ntwo.pdf'), 'one two.pdf');
    // Its hidden sign shows this program as `Billexe.pdf`, and turns the rest of the line.
    expect(nameWords('Bill\u202Efdp.exe'), 'Billfdp.exe');
    // The figures after a name in Arabic letters would stand before it.
    expect(nameWords('خطة'), '\u2068خطة\u2069');
    expect(
      stepWords(
        step(KnowledgeStepKind.search, about: 'خطة 2024'),
        languages['en']!,
      ),
      'Searched again: \u2068خطة 2024\u2069',
    );
  });

  test('a size is said as a person reads it', () {
    final AppLocalizations en = languages['en']!;
    expect(sizeWords(400, en), 'less than 1 MB');
    expect(sizeWords(1500000, en), '1.5\u00A0MB');
    expect(sizeWords(34000000, en), '34\u00A0MB');
    expect(sizeWords(2000000000, en), '2\u00A0GB');
    expect(sizeWords(1500000000000, languages['de']!), '1,5\u00A0TB');
    expect(sizeWords(1500000000, languages['fr']!), '1,5\u00A0Go');
  });

  test('the time that is left is said as roughly as it is known', () {
    final AppLocalizations en = languages['en']!;
    expect(timeLeftWords(20, en), 'less than a minute left');
    expect(timeLeftWords(70, en), 'about 1 minute left');
    expect(timeLeftWords(300, en), 'about 5 minutes left');
    expect(timeLeftWords(7200, en), 'about 2 hours left');
    expect(timeLeftWords(300000, en), 'about 3 days left');
  });

  test('a guess of how long something takes sounds like one', () {
    final AppLocalizations en = languages['en']!;
    expect(takesWords(0, en), 'a few minutes');
    expect(takesWords(740, en), 'about 10 minutes');
    expect(takesWords(3700, en), 'about 60 minutes');
    expect(takesWords(5400, en), 'about 2 hours');
    expect(takesWords(5000, languages['de']!), 'etwa 85 Minuten');
    expect(takesWords(300000, en), 'about 3 days');
  });
}
