import 'package:material_ui/material_ui.dart';

/// A camera's error, on the theme's error container, readable in both themes.
class ErrorNotice extends StatelessWidget {
  const ErrorNotice(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(8),
      color: scheme.errorContainer,
      child: Text(message, style: TextStyle(color: scheme.onErrorContainer)),
    );
  }
}
