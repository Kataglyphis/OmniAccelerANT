import 'package:anthology/Media/copy_text_button.dart';
import 'package:anthology/Theme/kataglyphis_theme.dart';
import 'package:anthology/app_shell.dart' show kAppShellFontFamily;
import 'package:anthology/constants.dart' show ColorSeed;
import 'package:anthology/l10n/anthology_localizations.dart';
import 'package:anthology/material_compatibility.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/errors/error_file.dart';

/// The folders of a path, up to its file name; the slashes of a web address follow a colon, a slash or a letter. A
/// folder can have brackets, as a second download, or an apostrophe, as a person's name.
final RegExp _folders = RegExp(
  r'(?<![\w:/\\.])(?:[A-Za-z]:)?[\\/]{1,2}(?:[^\\/:*?"<>|\r\n]+[\\/])+',
);

/// What the loader said about the Rust core, without the folders, which can name the person.
String startFailureDetails(Object error, StackTrace stack) =>
    errorNote(error, stack, words: '$error'.replaceAll(_folders, ''));

/// The window in the app's place when the Rust core did not load, in the system's language.
class StartFailure extends StatelessWidget {
  const StartFailure({super.key, required this.details});

  final String details;

  static ThemeData _theme(Brightness brightness) => kataglyphisTheme(
    brightness,
    ColorSeed.baseColor.color,
    kAppShellFontFamily,
  );

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'OmniAccelerANT',
    theme: _theme(Brightness.light),
    darkTheme: _theme(Brightness.dark),
    localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
      AppLocalizations.delegate,
      ...anthologyLocalizationsDelegates,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Builder(builder: _words),
          ),
        ),
      ),
    ),
  );

  Widget _words(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final ThemeData theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 16,
      children: <Widget>[
        Icon(Icons.error_outline, size: 48, color: theme.colorScheme.error),
        Text(
          l10n.startBroken,
          style: theme.textTheme.titleLarge,
          textAlign: TextAlign.center,
        ),
        Text(l10n.startInstallAgain, textAlign: TextAlign.center),
        CopyTextButton(
          text: details,
          tooltip: l10n.startCopyDetails,
          copiedTooltip: AnthologyLocalizations.of(context)!.copied,
          labelled: true,
        ),
      ],
    );
  }
}
