import 'package:anthology/Widgets/stage_start.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/l10n/shared_words.dart';

/// English, since the small models answer in English whatever the page's language.
const List<String> chatExamplePrompts = <String>[
  'What is the capital of France?',
  'Write a haiku about a cat watching the snow.',
  'Explain in two sentences what a neural network is.',
];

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
