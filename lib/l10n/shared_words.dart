import 'dart:ui';

import 'package:anthology/l10n/anthology_localizations.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';

/// The texts OrchestrANT shows too, from ANThology's catalogue in the app's language.
extension SharedWords on AppLocalizations {
  AnthologyLocalizations get shared =>
      lookupAnthologyLocalizations(Locale(localeName));
}
