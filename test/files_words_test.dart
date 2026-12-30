// The words of the Files mode: every state and refusal of the core has some, and none needs a dictionary.
@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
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
      expect(said[KnowledgeFailureKind.sourceOverlaps], contains('Papers'));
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
      },
    );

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

  test('a size is said as a person reads it', () {
    final AppLocalizations en = languages['en']!;
    expect(sizeWords(400, en), 'less than 1 MB');
    expect(sizeWords(1500000, en), '1.5 MB');
    expect(sizeWords(34000000, en), '34 MB');
    expect(sizeWords(2000000000, en), '2 GB');
    expect(sizeWords(1500000000000, languages['de']!), '1,5 TB');
    expect(sizeWords(1500000000, languages['fr']!), '1,5 Go');
  });

  test('the time that is left is said as roughly as it is known', () {
    final AppLocalizations en = languages['en']!;
    expect(timeLeftWords(20, en), 'less than a minute left');
    expect(timeLeftWords(70, en), 'about 1 minute left');
    expect(timeLeftWords(300, en), 'about 5 minutes left');
    expect(timeLeftWords(7200, en), 'about 2 hours left');
    expect(timeLeftWords(300000, en), 'about 3 days left');
  });
}
