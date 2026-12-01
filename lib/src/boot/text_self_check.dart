import 'package:omni_accelerant/src/rust/api/text.dart';

/// The tiny GenAI model's greedy answer to [textCheckPrompt] in [textCheckTokens] tokens.
const String textCheckPrompt = 'abc';
const String textCheckAnswer = 'defg';
const int textCheckTokens = 4;

/// Decodes the hub's tiny model on the CPU through the bundled GenAI; returns the answer, throws on a failed turn.
Future<String> runTextCheck(String modelDir) async {
  final StringBuffer answer = StringBuffer();
  await for (final TextEvent event in textGenerate(
    source: TextSource(modelDir: modelDir, provider: 'cpu'),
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
