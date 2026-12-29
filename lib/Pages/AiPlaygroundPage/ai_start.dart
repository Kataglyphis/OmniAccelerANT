import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';

/// English, since the small models answer in English whatever the page's language.
const List<String> chatExamplePrompts = <String>[
  'What is the capital of France?',
  'Write a haiku about a cat watching the snow.',
  'Explain in two sentences what a neural network is.',
];

/// The middle of an empty stage: an [icon] or a [title], what to know, and in [children] what to do next.
class AiStart extends StatelessWidget {
  const AiStart({
    super.key,
    this.icon,
    this.title,
    this.lines = const <String>[],
    this.children = const <Widget>[],
  });

  /// For a stage that will hold a picture.
  final IconData? icon;

  /// Null where another start above it has one, or an [icon] says it.
  final String? title;
  final List<String> lines;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 12,
    children: <Widget>[
      if (icon case final IconData icon)
        Icon(
          icon,
          size: 56,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      if (title case final String title)
        Text(
          title,
          style: Theme.of(context).textTheme.titleLarge,
          textAlign: TextAlign.center,
        ),
      for (final String line in lines) Text(line, textAlign: TextAlign.center),
      ...children,
    ],
  );
}

/// A small line under a start's button: where the model is kept, who answers.
class AiStartNote extends StatelessWidget {
  const AiStartNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Text(
      text,
      textAlign: TextAlign.center,
      style: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}

/// Questions to start with; one tap sends one.
class ExamplePrompts extends StatelessWidget {
  const ExamplePrompts({
    super.key,
    required this.prompts,
    required this.onSend,
  });

  final List<String> prompts;
  final ValueChanged<String> onSend;

  @override
  Widget build(BuildContext context) => AiStart(
    lines: <String>[AppLocalizations.of(context)!.aiBrowserExamples],
    children: <Widget>[
      Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: <Widget>[
          for (final String prompt in prompts)
            // No chip: that fades out what one line cannot hold.
            OutlinedButton(
              onPressed: () => onSend(prompt),
              child: Text(prompt, textAlign: TextAlign.center),
            ),
        ],
      ),
    ],
  );
}
