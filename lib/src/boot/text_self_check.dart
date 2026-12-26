import 'package:omni_accelerant/src/rust/api/text.dart';

/// The tiny GenAI model's greedy answer to [textCheckPrompt] in [textCheckTokens] tokens.
const String textCheckPrompt = 'abc';
const String textCheckAnswer = 'defg';
const int textCheckTokens = 4;

/// A schema with one legal answer, a token the tiny model alone never predicts.
const String textCheckSchema = '{"enum":[7]}';
const String textCheckSchemaAnswer = '7';
const int textCheckSchemaTokens = 8;

/// Decodes the hub's tiny model through the bundled GenAI on [provider], within [textCheckSchema] when [structured];
/// returns the answer, throws on a failed turn.
Future<String> runTextCheck(
  String modelDir, {
  String provider = 'cpu',
  bool structured = false,
}) async {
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
    options: TextOptions(
      tools: const <TextTool>[],
      toolChoice: TextToolChoice.auto,
      maxNewTokens: structured ? textCheckSchemaTokens : textCheckTokens,
      temperature: 0,
      topP: 1,
      topK: 50,
      jsonSchema: structured ? textCheckSchema : null,
      stop: const <String>[],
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
/// both answers and the error from it.
Future<(String, int)> textCheckCommand(
  List<String> args, {
  required Future<void> Function() init,
  required void Function(String path, Map<String, Object?> report) writeReport,
}) async {
  final String provider = args.length == 4 ? args[2] : 'cpu';
  String? answer;
  String? schemaAnswer;
  Object? failure;
  try {
    await init();
    answer = await runTextCheck(args[1], provider: provider);
    schemaAnswer = await runTextCheck(
      args[1],
      provider: provider,
      structured: true,
    );
  } catch (error) {
    failure = error;
  }
  if (args.length == 4) {
    writeReport(args[3], <String, Object?>{
      'provider': provider,
      'answer': answer,
      'schema_answer': schemaAnswer,
      'error': failure?.toString(),
    });
  }
  if (failure != null) return ('Text check failed: $failure', 1);
  return (
    'Text check on $provider: "$textCheckPrompt" decoded to "$answer", '
        '"$textCheckAnswer" required; within a schema to "$schemaAnswer", '
        '"$textCheckSchemaAnswer" required.',
    answer == textCheckAnswer && schemaAnswer == textCheckSchemaAnswer ? 0 : 1,
  );
}
