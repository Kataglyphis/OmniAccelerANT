import 'package:anthology/Url/browser_helper.dart';
import 'package:material_ui/material_ui.dart';

import 'package:omni_accelerant/Pages/AboutMePage/error_report.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/errors/error_file.dart';
import 'package:omni_accelerant/src/updates/update_check.dart';

/// The app's version, a newer one with its download page, the switch for the question to GitHub, and the noted errors.
class VersionSection extends StatefulWidget {
  const VersionSection({super.key, required this.check, this.errors});

  final UpdateCheck check;

  /// Null where the app notes none.
  final ErrorFile? errors;

  @override
  State<VersionSection> createState() => _VersionSectionState();
}

class _VersionSectionState extends State<VersionSection> {
  bool _shown = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool shown = TickerMode.valuesOf(context).enabled;
    // IndexedStack keeps this state mounted; a fresh showing is the page visit, including a retry after an error.
    if (shown && !_shown) widget.check.run();
    _shown = shown;
  }

  @override
  void didUpdateWidget(covariant VersionSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_shown && !identical(oldWidget.check, widget.check)) {
      widget.check.run();
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final UpdateCheck check = widget.check;
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[check.enabled, check.newer]),
      builder: (BuildContext context, _) {
        final String? newer = check.enabled.value ? check.newer.value : null;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              l10n.appVersion(check.installed),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (newer != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: FilledButton.tonalIcon(
                  icon: const Icon(Icons.download),
                  label: Text(l10n.appNewVersion(newer)),
                  onPressed: () => BrowserHelper.open(check.latestReleasePage),
                ),
              ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.appCheckForVersions),
              subtitle: Text(l10n.appCheckForVersionsHint),
              value: check.enabled.value,
              onChanged: (bool on) {
                check.enabled.value = on;
                check.run();
              },
            ),
            if (widget.errors case final ErrorFile file)
              ErrorReportButton(file: file),
          ],
        );
      },
    );
  }
}
