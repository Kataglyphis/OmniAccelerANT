import 'package:anthology/Widgets/mode_header.dart' hide PageMode;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:omni_accelerant/l10n/app_localizations.dart';

/// The widest column of a group's heading and of its pages; only the live page's body is wider.
const double groupColumnWidth = pageColumnWidth;

/// One entry of a group's switch, such as Live or Chat: a page of its own, or one of the views of a shared page.
mixin PageMode {
  IconData get icon;

  /// The page the mode is on, as the page table spells it.
  String get route;

  /// What else a search in the command palette finds the mode by, such as the page's old name.
  List<String> get keywords;

  String label(AppLocalizations l10n);

  /// Tells a page with several modes to show this one; the route says it for all others.
  void choose() {}
}

/// The heading over every page of a group and the switch between them: one line on a wide window, two on a phone.
class GroupHeader<M extends PageMode> extends StatelessWidget {
  const GroupHeader({
    super.key,
    required this.title,
    required this.offered,
    required this.mode,
    required this.switchKey,
  });

  /// The group's name, the same word as on the rail.
  final String title;

  /// The modes that run here, in the order the switch shows them; a single one needs no switch.
  final List<M> offered;

  /// The page this header stands on.
  final M mode;

  final Key switchKey;

  void _open(BuildContext context, M next) {
    next.choose();
    // A page with several modes listens to the choice; only another page has to be opened.
    if (next.route != mode.route) context.go(next.route);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    return ModeHeader<M>(
      title: title,
      switchKey: switchKey,
      modes: <({M value, Widget icon, String label})>[
        for (final M one in offered)
          (value: one, icon: Icon(one.icon), label: one.label(l10n)),
      ],
      mode: mode,
      onSelected: (M next) => _open(context, next),
    );
  }
}
