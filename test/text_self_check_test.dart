@TestOn('vm')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:omni_accelerant/src/boot/text_self_check.dart';
import 'package:omni_accelerant/src/rust/api/text.dart';
import 'package:omni_accelerant/src/rust/frb_generated.dart';

class _Generator extends Fake implements RustLibApi {
  List<TextEvent> events = const <TextEvent>[];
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
