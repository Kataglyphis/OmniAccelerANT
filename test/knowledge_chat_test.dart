import 'package:flutter_test/flutter_test.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/files/answer_list.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_chat.dart';
import 'package:omni_accelerant/src/rust/api/knowledge.dart';
import 'package:omni_accelerant/src/rust/api/text.dart';

import 'support/fake_knowledge.dart';

const TextSource _here = TextSource(modelDir: '/models/qwen', provider: 'cpu');
const TextSource _elsewhere = TextSource(
  baseUrl: 'http://192.0.2.10:8080',
  provider: 'cpu',
);

Future<void> _settle() => pumpEventQueue(times: 20);

void main() {
  late FakeKnowledge index;
  late KnowledgeChat chat;
  setUp(() {
    index = FakeKnowledge();
    chat = KnowledgeChat(index);
  });
  tearDown(() => chat.dispose());

  Future<void> say(List<KnowledgeEvent> events) async {
    events.forEach(index.answer!.add);
    await _settle();
  }

  Future<void> finish(List<KnowledgeEvent> events) async {
    await say(events);
    await index.answer!.close();
    await _settle();
  }

  test(
    'the sources stand there before the answer, and the last list counts',
    () async {
      chat.ask('When does it end?', _here);
      expect((chat.busy, chat.answers.single.found), (true, null));
      await say(<KnowledgeEvent>[
        sourcesEvent(
          found(places: <KnowledgePlace>[place(1)], preliminary: true),
        ),
      ]);
      expect(chat.answers.single.found!.places, hasLength(1));
      expect(chat.answers.single.text, isEmpty);
      await finish(<KnowledgeEvent>[
        sourcesEvent(found(places: <KnowledgePlace>[place(2), place(1)])),
        pieceEvent('In May '),
        pieceEvent('[1].'),
        doneEvent(),
      ]);
      final FileAnswer answer = chat.answers.single;
      expect(answer.found!.places.first.file.id, 2);
      expect(answer.text, 'In May [1].');
      expect(
        (chat.busy, answer.running, answer.nothing, answer.unproven),
        (false, false, false, false),
      );
    },
  );

  test('a question that goes on takes the answer before along', () async {
    chat.ask('When does it end?', _here);
    await finish(<KnowledgeEvent>[pieceEvent('In May [1].'), doneEvent()]);
    chat.ask('And what does it cost?', _here);
    expect(index.questions.first.before, isNull);
    expect(
      index.questions.last.before,
      const KnowledgeTurn(question: 'When does it end?', answer: 'In May [1].'),
    );
  });

  test('a question without an answer is none that goes on', () async {
    chat.ask('When does it end?', _here);
    await finish(<KnowledgeEvent>[
      failedEvent(refusal(KnowledgeFailureKind.nothingFits)),
    ]);
    expect(chat.answers.single.failure?.kind, KnowledgeFailureKind.nothingFits);
    chat.ask('Again', _here);
    expect(index.questions.last.before, isNull);
  });

  test(
    'nothing found, an answer without a source and a stop are told apart',
    () async {
      chat.ask('a', _here);
      await finish(<KnowledgeEvent>[
        sourcesEvent(found()),
        doneEvent(cited: <int>[], shown: 0),
      ]);
      expect(
        (chat.answers.last.nothing, chat.answers.last.unproven),
        (true, false),
      );
      chat.ask('b', _here);
      await finish(<KnowledgeEvent>[
        pieceEvent('Perhaps.'),
        doneEvent(cited: <int>[]),
      ]);
      expect(
        (chat.answers.last.nothing, chat.answers.last.unproven),
        (false, true),
      );
      chat.ask('c', _here);
      chat.stop();
      expect(index.calls, <String>['askStop']);
      await finish(<KnowledgeEvent>[
        doneEvent(cited: <int>[], shown: 0, finish: TextFinishReason.cancelled),
      ]);
      expect(
        (chat.answers.last.nothing, chat.answers.last.stopped),
        (false, true),
      );
    },
  );

  test(
    'a stream that ends or breaks without a word leaves no waiting page',
    () async {
      chat.ask('a', _here);
      await finish(<KnowledgeEvent>[]);
      expect(chat.busy, isFalse);
      expect(chat.answers.last.failure?.kind, KnowledgeFailureKind.internal);
      chat.ask('b', _here);
      index.answer!.addError(refusal(KnowledgeFailureKind.notThisComputer));
      await finish(<KnowledgeEvent>[]);
      expect(
        chat.answers.last.failure?.kind,
        KnowledgeFailureKind.notThisComputer,
      );
    },
  );

  test('sources without a word of an answer are told as that', () async {
    chat.ask('a', _here);
    await finish(<KnowledgeEvent>[
      sourcesEvent(found(places: <KnowledgePlace>[place(1)])),
      pieceEvent(' \n'),
      doneEvent(cited: <int>[]),
    ]);
    expect(
      (
        chat.answers.last.silent,
        chat.answers.last.unproven,
        chat.answers.last.nothing,
      ),
      (true, false, false),
    );
    chat.ask('b', _here);
    await finish(<KnowledgeEvent>[pieceEvent('In May [1].'), doneEvent()]);
    expect(chat.answers.last.silent, isFalse);
  });

  test('a page that goes away ends its answer', () async {
    final KnowledgeChat gone = KnowledgeChat(index)..ask('a', _here);
    gone.dispose();
    expect(index.calls, <String>['askStop']);
  });

  test(
    'a model on another computer is known before the first question',
    () async {
      index.modelRefusal = refusal(KnowledgeFailureKind.notThisComputer);
      await chat.check(_elsewhere);
      expect(chat.elsewhere, isTrue);
      index.modelRefusal = null;
      await chat.check(_here);
      expect(chat.elsewhere, isFalse);
      expect(index.questions, isEmpty);
    },
  );

  test('only the numbers of the sources become links', () {
    expect(linkSources('In May [1].', 2), r'In May [\[1\]](#source-1).');
    expect(
      linkSources('Both [1, 2]', 2),
      r'Both [\[1\]](#source-1) [\[2\]](#source-2)',
    );
    expect(linkSources('Not [3], not [x]', 2), 'Not [3], not [x]');
    // A small model repeats a figure without an end now and then.
    final String endless = 'No. [${'7' * 40}]';
    expect(linkSources(endless, 2), endless);
    expect(
      linkSources('[1](https://example.invalid)', 2),
      '[1](https://example.invalid)',
    );
  });
}
