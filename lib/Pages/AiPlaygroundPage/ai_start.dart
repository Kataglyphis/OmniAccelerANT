import 'package:anthology/Widgets/stage_start.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/l10n/shared_words.dart';

/// Questions to try in the chat, in the page's language.
List<String> chatExamplePrompts(AppLocalizations l10n) => <String>[
  l10n.aiExampleFrance,
  l10n.aiExampleHaiku,
  l10n.aiExampleNetwork,
];

/// Marks the model to take first.
class RecommendedMark extends StatelessWidget {
  const RecommendedMark({super.key});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: <Widget>[
        Icon(Icons.star, size: 16, color: theme.colorScheme.primary),
        Text(
          AppLocalizations.of(context)!.aiModelRecommended,
          style: theme.textTheme.labelLarge?.copyWith(
            color: theme.colorScheme.primary,
          ),
        ),
      ],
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
  Widget build(BuildContext context) => StageStart(
    lines: <String>[AppLocalizations.of(context)!.shared.aiBrowserExamples],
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
