import 'package:omni_accelerant/src/rust/api/text.dart';

/// The tiny GenAI model's greedy answer to [textCheckPrompt] in [textCheckTokens] tokens.
const String textCheckPrompt = 'abc';
const String textCheckAnswer = 'defg';
const int textCheckTokens = 4;

/// Decodes the hub's tiny model through the bundled GenAI on [provider]; returns the answer, throws on a failed turn.
Future<String> runTextCheck(String modelDir, {String provider = 'cpu'}) async {
  final StringBuffer answer = StringBuffer();
  await for (final TextEvent event in textGenerate(
    source: TextSource(modelDir: modelDir, provider: provider),
    messages: const <TextMessage>[
      TextMessage(
        toolCalls: <TextToolCall>[],
        role: 'user',
        content: textCheckPrompt,
      ),
    ],
    options: const TextOptions(
      tools: <TextTool>[],
      toolChoice: TextToolChoice.auto,
      maxNewTokens: textCheckTokens,
      temperature: 0,
      topP: 1,
      topK: 50,
      stop: <String>[],
    ),
  )) {
    if (event.kind == TextEventKind.piece) answer.write(event.text ?? '');
    if (event.kind == TextEventKind.failed) {
      throw StateError(
        '${event.failure?.kind.name}: ${event.failure?.message}',
      );
    }
  }
  return answer.toString();
}

/// `--text-check MODEL [PROVIDER REPORT]`: the exit message and code; with a report the GPU receipt reads the provider,
/// answer and error from it.
Future<(String, int)> textCheckCommand(
  List<String> args, {
  required Future<void> Function() init,
  required void Function(String path, Map<String, Object?> report) writeReport,
}) async {
  final String provider = args.length == 4 ? args[2] : 'cpu';
  String? answer;
  Object? failure;
  try {
    await init();
    answer = await runTextCheck(args[1], provider: provider);
  } catch (error) {
    failure = error;
  }
  if (args.length == 4) {
    writeReport(args[3], <String, Object?>{
      'provider': provider,
      'answer': answer,
      'error': failure?.toString(),
    });
  }
  if (failure != null) return ('Text check failed: $failure', 1);
  return (
    'Text check on $provider: "$textCheckPrompt" decoded to "$answer", '
        '"$textCheckAnswer" required.',
    answer == textCheckAnswer ? 0 : 1,
  );
}
