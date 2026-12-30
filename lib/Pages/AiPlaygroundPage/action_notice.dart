import 'package:anthology/Widgets/Status/status_widgets.dart';
import 'package:material_ui/material_ui.dart';

/// A boxed status with what can be done about it.
class ActionNotice extends StatelessWidget {
  const ActionNotice({
    super.key,
    required this.words,
    required this.tone,
    required this.icon,
    this.detail,
    this.live = false,
    this.actions = const <Widget>[],
  });

  final String words;
  final StatusTone tone;
  final IconData icon;

  /// The technical side of it.
  final String? detail;

  /// Whether a screen reader says it as it appears; an error always is.
  final bool live;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    spacing: 8,
    children: <Widget>[
      SizedBox(
        width: double.infinity,
        child: StatusNotice(
          tone: tone,
          lines: <String>[words],
          icon: icon,
          detail: detail,
          live: live,
        ),
      ),
      if (actions.isNotEmpty) Wrap(spacing: 8, children: actions),
    ],
  );
}
