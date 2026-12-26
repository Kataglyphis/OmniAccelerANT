@TestOn('vm')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:omni_accelerant/src/boot/text_self_check.dart';
import 'package:omni_accelerant/src/rust/api/text.dart';
import 'package:omni_accelerant/src/rust/frb_generated.dart';

class _Generator extends Fake implements RustLibApi {
  List<TextEvent> events = const <TextEvent>[];

  /// What a turn with a schema answers; `null` gives it [events] too.
  String? schemaAnswer;
  TextSource? source;
  List<TextMessage>? messages;
  TextOptions? options;

  @override
  Stream<TextEvent> crateApiTextTextGenerate({
    required TextSource source,
    required List<TextMessage> messages,
    required TextOptions options,
  }) {
    this.source = source;
    this.messages = messages;
    this.options = options;
    final String? structured = schemaAnswer;
    if (options.jsonSchema != null && structured != null) {
      return Stream<TextEvent>.value(
        TextEvent(
          toolCalls: const <TextToolCall>[],
          kind: TextEventKind.piece,
          text: structured,
        ),
      );
    }
    return Stream<TextEvent>.fromIterable(events);
  }
}

void main() {
  final _Generator api = _Generator();
  setUpAll(() => RustLib.initMock(api: api));

  test(
    'decodes the tiny model greedily on the CPU and joins the pieces',
    () async {
      api.events = const <TextEvent>[
        TextEvent(
          toolCalls: <TextToolCall>[],
          kind: TextEventKind.piece,
          text: 'de',
        ),
        TextEvent(
          toolCalls: <TextToolCall>[],
          kind: TextEventKind.piece,
          text: 'fg',
        ),
        TextEvent(
          toolCalls: <TextToolCall>[],
          kind: TextEventKind.done,
          finishReason: TextFinishReason.length,
        ),
      ];
      expect(await runTextCheck('/models/tiny'), textCheckAnswer);
      expect(
        (api.source?.modelDir, api.source?.provider),
        ('/models/tiny', 'cpu'),
      );
      expect(api.messages?.single.content, textCheckPrompt);
      expect(
        (api.options?.maxNewTokens, api.options?.temperature),
        (textCheckTokens, 0),
      );
    },
  );

  test('decodes on the provider the GPU receipt names', () async {
    api.events = const <TextEvent>[
      TextEvent(
        toolCalls: <TextToolCall>[],
        kind: TextEventKind.piece,
        text: 'defg',
      ),
    ];
    expect(await runTextCheck('/models/tiny', provider: 'cuda'), 'defg');
    expect(api.source?.provider, 'cuda');
  });

  group('textCheckCommand', () {
    final List<(String, Map<String, Object?>)> reports =
        <(String, Map<String, Object?>)>[];
    void write(String path, Map<String, Object?> report) =>
        reports.add((path, report));
    setUp(() {
      reports.clear();
      api.schemaAnswer = textCheckSchemaAnswer;
    });
    tearDown(() => api.schemaAnswer = null);

    test('without a report it decodes on the CPU and writes nothing', () async {
      api.events = const <TextEvent>[
        TextEvent(
          toolCalls: <TextToolCall>[],
          kind: TextEventKind.piece,
          text: 'defg',
        ),
      ];
      final (String message, int code) = await textCheckCommand(
        <String>['--text-check', '/models/tiny'],
        init: () async {},
        writeReport: write,
      );
      expect(code, 0);
      expect(message, startsWith('Text check on cpu:'));
      expect(api.options?.jsonSchema, textCheckSchema);
      expect(api.source?.provider, 'cpu');
      expect(reports, isEmpty);
    });

    test('a GPU decode reports its provider and answer', () async {
      api.events = const <TextEvent>[
        TextEvent(
          toolCalls: <TextToolCall>[],
          kind: TextEventKind.piece,
          text: 'dexx',
        ),
      ];
      final (_, int code) = await textCheckCommand(
        <String>['--text-check', '/models/tiny', 'cuda', '/r.json'],
        init: () async {},
        writeReport: write,
      );
      expect(code, 1);
      expect(reports.single.$1, '/r.json');
      expect(reports.single.$2, <String, Object?>{
        'provider': 'cuda',
        'answer': 'dexx',
        'schema_answer': '7',
        'error': null,
      });
    });

    test('an answer outside the schema fails', () async {
      api
        ..schemaAnswer = 'h'
        ..events = const <TextEvent>[
          TextEvent(
            toolCalls: <TextToolCall>[],
            kind: TextEventKind.piece,
            text: 'defg',
          ),
        ];
      final (_, int code) = await textCheckCommand(
        <String>['--text-check', '/models/tiny', 'cuda', '/r.json'],
        init: () async {},
        writeReport: write,
      );
      expect(code, 1);
      expect(reports.single.$2['schema_answer'], 'h');
    });

    test('a refused provider reports its error and fails', () async {
      final (String message, int code) = await textCheckCommand(
        <String>['--text-check', '/models/tiny', 'migraphx', '/r.json'],
        init: () async => throw StateError('no GenAI route'),
        writeReport: write,
      );
      expect(
        (message, code),
        ('Text check failed: Bad state: no GenAI route', 1),
      );
      expect(reports.single.$2['answer'], isNull);
      expect(reports.single.$2['error'], 'Bad state: no GenAI route');
    });
  });

  test('a failed turn throws with its kind and message', () async {
    api.events = const <TextEvent>[
      TextEvent(
        toolCalls: <TextToolCall>[],
        kind: TextEventKind.failed,
        failure: TextFailure(
          kind: TextFailureKind.modelLoadFailed,
          message: 'no GenAI',
        ),
      ),
    ];
    await expectLater(
      runTextCheck('/missing'),
      throwsA(
        isA<StateError>().having(
          (StateError e) => e.message,
          'message',
          'modelLoadFailed: no GenAI',
        ),
      ),
    );
  });
}
