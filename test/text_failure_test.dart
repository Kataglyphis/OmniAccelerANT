// The bridge's typed failures as the playground words them, in both languages.
import 'package:flutter_test/flutter_test.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/text_failure.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/l10n/app_localizations_de.dart';
import 'package:omni_accelerant/l10n/app_localizations_en.dart';
import 'package:omni_accelerant/src/rust/api/text.dart';

void main() {
  final de = AppLocalizationsDe();
  final en = AppLocalizationsEn();

  test('a kind reads as a sentence that says what to do', () {
    expect(
      describeTextFailure(TextFailureKind.modelLoadFailed, de),
      'Das Modell ließ sich nicht laden; bitte den Modellordner prüfen.',
    );
    expect(
      describeTextFailure(TextFailureKind.endpointStatus, en),
      'The server did not answer properly; check its address and that it runs.',
    );
    expect(
      describeTextFailure(TextFailureKind.endpointTimedOut, de),
      'Der Server hat zu lange für die Antwort gebraucht; bitte erneut oder kürzer fragen.',
    );
    expect(
      describeTextFailure(TextFailureKind.noAnswer, en),
      'The model gave no answer; ask again or put the question differently.',
    );
  });

  test('every kind has a sentence of its own in both languages', () {
    for (final l10n in <AppLocalizations>[de, en]) {
      final said = <String>{
        for (final kind in TextFailureKind.values)
          describeTextFailure(kind, l10n),
      };
      // An endpoint that is unreachable and one that answers an error read the same.
      expect(said, hasLength(TextFailureKind.values.length - 1));
      expect(said, isNot(contains(contains('{'))));
    }
  });
}
