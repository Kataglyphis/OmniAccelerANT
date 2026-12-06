import 'dart:ui' show Locale;

import 'package:omni_accelerant/app_pages.dart';

/// `?lang=en` on the page's address, so a link or a screenshot can ask for one language.
Locale? localeFromUrl(Uri url) {
  final String? lang = url.queryParameters['lang'];
  if (lang == null || !RegExp(r'^[A-Za-z]{2,3}$').hasMatch(lang)) {
    return null;
  }
  return Locale(lang.toLowerCase());
}

/// The language the app starts in, before the OS's (TP-W9.6): `?lang=` on the address, then the one the visitor
/// picked last time; `null` leaves it to the OS's or browser's languages.
Locale? startLocale(Uri url, String? savedLanguage) =>
    localeFromUrl(url) ??
    (savedLanguage == null || savedLanguage.isEmpty
        ? null
        : Locale(savedLanguage));

/// The rail page to open on when the address names none; the hosted showcase sets it, since its static host has no camera.
const String hostedStartRoute = String.fromEnvironment('OMNI_START_ROUTE');

/// [route]'s index among the target's rail [pages], which come first in the router's page list; [fallback] for an
/// unknown or empty route, or one the target does not run.
int startPageIndex(String route, int fallback, List<AppPage> pages) {
  final int index = pages.indexWhere((AppPage page) => page.route == route);
  return index >= 0 ? index : fallback;
}
