import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/link.dart';

import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/l10n/shared_words.dart';

/// Where the owner's blog stands.
final Uri blogAddress = Uri.parse('https://jonasheinle.de/#/landingPage');

/// Opens the owner's blog in a tab or browser of its own; the app itself holds no posts.
class BlogLink extends StatelessWidget {
  const BlogLink({super.key});

  @override
  Widget build(BuildContext context) => Link(
    uri: blogAddress,
    target: LinkTarget.blank,
    builder: (context, followLink) => FilledButton.tonalIcon(
      onPressed: followLink,
      icon: const Icon(Icons.open_in_new),
      label: Text(AppLocalizations.of(context)!.shared.aboutMeBlog),
    ),
  );
}
