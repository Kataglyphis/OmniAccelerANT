import 'package:material_ui/material_ui.dart';

/// A titled card of the profiling page.
class ProfilingSection extends StatelessWidget {
  const ProfilingSection({
    super.key,
    required this.title,
    this.hint,
    required this.child,
  });

  final String title;

  /// How to read what the card shows.
  final String? hint;
  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
    // A screen reader would otherwise read the whole card as one heading.
    semanticContainer: false,
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: <Widget>[
          Semantics(
            header: true,
            child: Text(title, style: Theme.of(context).textTheme.titleMedium),
          ),
          if (hint case final String hint) Text(hint),
          child,
        ],
      ),
    ),
  );
}
