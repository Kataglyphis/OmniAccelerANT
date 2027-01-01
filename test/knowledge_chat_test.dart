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

  /// What went along with the last question: the one before it, its answer and those before that.
  (String, String, String)? before() => switch (index.questions.last.before) {
    final KnowledgeTurn turn => (
      turn.question,
      turn.answer,
      turn.earlier.join(' '),
    ),
    null => null,
  };

  /// What the page says about the last answer besides its words.
  String told() {
    final FileAnswer last = chat.answers.last;
    return <String>[
      if (last.nothing) 'nothing',
      if (last.silent) 'silent',
      if (last.unproven) 'unproven',
      if (last.failure != null) 'failed',
    ].join(' ');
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

  test('nothing after its last word changes an answer', () async {
    for (final KnowledgeEvent late in <KnowledgeEvent>[
      sourcesEvent(found()),
      pieceEvent('More'),
      doneEvent(cited: <int>[], shown: 0),
      failedEvent(refusal(KnowledgeFailureKind.storage)),
    ]) {
      chat.ask('When does it end?', _here);
      final List<KnowledgeEvent> whole = <KnowledgeEvent>[
        sourcesEvent(found(places: <KnowledgePlace>[place(1)])),
        pieceEvent('In May [1].'),
        doneEvent(),
      ];
      await say(whole);
      final FileAnswer ended = chat.answers.last;
      await finish(<KnowledgeEvent>[late]);
      expect(chat.answers.last, same(ended), reason: late.kind.name);
      expect(chat.busy, isFalse);
    }
  });

  test('a question that goes on takes the answer before along', () async {
    chat.ask('When does it end?', _here);
    await finish(<KnowledgeEvent>[pieceEvent('In May [1].'), doneEvent()]);
    chat.ask('And what does it cost?', _here);
    expect(index.questions.first.before, isNull);
    expect(before(), ('When does it end?', 'In May [1].', ''));
  });

  test(
    'a chain hands over three earlier questions, the oldest first',
    () async {
      for (final String question in <String>['a', 'b', 'c', 'd', 'e']) {
        chat.ask(question, _here);
        await finish(<KnowledgeEvent>[
          pieceEvent('$question [1].'),
          doneEvent(),
        ]);
      }
      chat.ask('And before that?', _here);
      expect(before(), ('e', 'e [1].', 'b c d'));
      await finish(<KnowledgeEvent>[pieceEvent('f [1].'), doneEvent()]);
      chat
        ..clear()
        ..ask('A new one', _here);
      expect(index.questions.last.before, isNull);
    },
  );

  test('a stopped or failed answer leaves the next question alone', () async {
    chat.ask('When does it end?', _here);
    await finish(<KnowledgeEvent>[
      pieceEvent('In'),
      failedEvent(refusal(KnowledgeFailureKind.nothingFits)),
    ]);
    expect(chat.answers.single.failure?.kind, KnowledgeFailureKind.nothingFits);
    chat.ask('Again: when?', _here);
    expect(index.questions.last.before, isNull);
    await finish(<KnowledgeEvent>[pieceEvent('In May [1].'), doneEvent()]);
    chat.ask('And the car?', _here);
    await finish(<KnowledgeEvent>[
      pieceEvent('The car is'),
      doneEvent(cited: <int>[], finish: TextFinishReason.cancelled),
    ]);
    chat.ask('And the boat?', _here);
    expect(before(), ('Again: when?', 'In May [1].', ''));
  });

  test(
    'a question that found nothing gives the next one its meaning',
    () async {
      chat.ask('What did the boat cost in 2025?', _here);
      await finish(<KnowledgeEvent>[
        sourcesEvent(found()),
        doneEvent(cited: <int>[], shown: 0),
      ]);
      chat.ask('And in 2024?', _here);
      expect(before(), ('What did the boat cost in 2025?', '', ''));
    },
  );

  test('what the core counts needs no model and no source', () async {
    chat.ask('How many bills?', null);
    expect(index.asked.single.modelDir, isEmpty);
    await finish(<KnowledgeEvent>[
      sourcesEvent(found(places: <KnowledgePlace>[place(1)], counted: 1)),
      pieceEvent('1 file fits: car.pdf [1].'),
      doneEvent(),
    ]);
    expect((told(), chat.answers.last.needsModel), ('', false));
    chat.ask('How many boats?', null);
    await finish(<KnowledgeEvent>[
      sourcesEvent(found(counted: 0)),
      pieceEvent('0 files fit.'),
      doneEvent(cited: <int>[], shown: 0),
    ]);
    expect((told(), chat.answers.last.needsModel), ('', false));
  });

  test('a question that needs a model says so where there is none', () async {
    const KnowledgeFailure unloaded = KnowledgeFailure(
      kind: KnowledgeFailureKind.model,
      text: TextFailureKind.modelLoadFailed,
    );
    Future<bool> needs(TextSource? model, KnowledgeFailure failure) async {
      chat.ask('When does it end?', model);
      await finish(<KnowledgeEvent>[failedEvent(failure)]);
      return chat.answers.last.needsModel;
    }

    expect(await needs(null, unloaded), isTrue);
    expect(await needs(_here, unloaded), isFalse);
    expect(
      await needs(_elsewhere, refusal(KnowledgeFailureKind.notThisComputer)),
      isTrue,
    );
    expect(await needs(null, refusal(KnowledgeFailureKind.storage)), isFalse);
  });

  group('files nobody read', () {
    final KnowledgeFile scan = file(
      5,
      path: 'post/Rent (2) [3].pdf',
      state: KnowledgeFileState.scan,
    );
    final KnowledgeFile other = file(
      6,
      path: 'post/1.pdf',
      state: KnowledgeFileState.locked,
    );

    Future<FileAnswer> answered(KnowledgeFound found, String text) async {
      chat.ask('a', _here);
      await say(<KnowledgeEvent>[sourcesEvent(found), pieceEvent(text)]);
      expect(chat.answers.last.unsaid, isEmpty, reason: 'it still writes');
      await finish(<KnowledgeEvent>[doneEvent()]);
      return chat.answers.last;
    }

    test('are left to the page unless the answer names them', () async {
      final FileAnswer answer = await answered(
        found(
          places: <KnowledgePlace>[place(1)],
          byName: <KnowledgeFile>[
            file(1),
            other,
            file(7, path: 'tax.pdf'),
          ],
          unread: <KnowledgeFile>[scan, other],
        ),
        // The core writes the brackets of a name anew.
        'In May [1].\nNot read: post/Rent (2) (3).pdf (a scan); post/21.pdf',
      );
      expect(answer.unsaid, <KnowledgeFile>[other]);
      expect(answer.named.map((KnowledgeFile f) => f.id), <int>[7, 5]);
    });

    test('are named without their folder in a number or a list', () async {
      final KnowledgeFound rows = found(
        places: <KnowledgePlace>[place(5), place(6)],
        unread: <KnowledgeFile>[scan, other],
        counted: 2,
      );
      final FileAnswer whole = await answered(
        rows,
        '2 files fit: Rent (2) (3).pdf (a scan) [1], 1.pdf (locked) [2].',
      );
      expect(whole.unsaid, isEmpty);
      final FileAnswer cut = await answered(
        rows,
        '3 files fit: Rent (2) (3).pdf (a scan) [1], 21.pdf [3] and 1 more.',
      );
      expect(cut.unsaid, <KnowledgeFile>[other]);
      expect(cut.named, isEmpty, reason: 'its place is there');
    });

    test('are all left to the page when the answer was stopped', () async {
      chat.ask('a', _here);
      await finish(<KnowledgeEvent>[
        sourcesEvent(found(unread: <KnowledgeFile>[scan, other])),
        doneEvent(cited: <int>[], shown: 0, finish: TextFinishReason.cancelled),
      ]);
      expect(chat.answers.last.unsaid, <KnowledgeFile>[scan, other]);
    });
  });

  test('a file with orders is named once', () async {
    final KnowledgeFile spam = file(9, path: 'mails/spam.eml');
    chat.ask('How many mails?', _here);
    await say(<KnowledgeEvent>[
      sourcesEvent(found(withheld: <KnowledgeFile>[spam], counted: 0)),
    ]);
    expect(chat.answers.last.withheld, <KnowledgeFile>[spam]);
    await finish(<KnowledgeEvent>[
      pieceEvent('0 files fit.\nLeft out: spam.eml.'),
      doneEvent(cited: <int>[], shown: 0),
    ]);
    expect(chat.answers.last.withheld, isEmpty);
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

  test('an answer that is not certain is taken back, everywhere', () async {
    const String told = 'I did not find this for certain in your files.';
    chat.ask('What does it cost?', _here);
    await say(<KnowledgeEvent>[
      sourcesEvent(
        found(
          places: <KnowledgePlace>[for (int id = 1; id < 5; id++) place(id)],
        ),
      ),
      pieceEvent('It costs 219 euros.'),
    ]);
    expect(chat.answers.last.best, isEmpty);
    expect(chat.answers.last.order, <int>[0, 1, 2, 3]);
    await finish(<KnowledgeEvent>[
      doneEvent(
        cited: <int>[],
        shown: 4,
        finish: TextFinishReason.length,
        // A number without a place, or one twice, would be a fault of the core, and no reason to break.
        unsure: unsure(places: <int>[3, 9, 0, 1, 3], text: told),
      ),
    ]);
    final FileAnswer last = chat.answers.last;
    expect(last.text, told);
    expect(last.best, <int>{2, 0});
    expect(last.order, <int>[2, 0, 1, 3]);
    expect((last.unproven, last.cut, last.silent), (false, false, false));
    chat.ask('And when?', _here);
    expect(before(), ('What does it cost?', told, ''));
  });

  test('a line behind an answer proves it, whoever names the place', () async {
    chat.ask('When?', _here);
    await finish(<KnowledgeEvent>[
      sourcesEvent(found(places: <KnowledgePlace>[place(1), place(2)])),
      pieceEvent('On 31 May 2025.'),
      doneEvent(
        cited: <int>[],
        shown: 2,
        finish: TextFinishReason.length,
        evidence: <KnowledgeEvidence>[
          evidence(2, 'Ends on 31 May 2025.', <String>['Ends on 31 May 2025.']),
        ],
      ),
    ]);
    final FileAnswer last = chat.answers.last;
    expect((last.unproven, last.cut), (false, true));
    expect(last.evidenceAt(0), isNull);
    expect(last.evidenceAt(1)?.place, 2);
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

  test('the name of a file is no Markdown', () {
    final List<KnowledgeFile> files = <KnowledgeFile>[
      file(1, path: 'post/1. Reminder.pdf'),
      file(2, path: 'post/_old_.pdf'),
      file(3, path: 'two\nlines.pdf'),
      file(4, path: '[1]'),
      file(5, path: 'Offer [2] _x_.pdf'),
    ];
    expect(
      keepNames('3 files fit:\n- 1. Reminder.pdf [1]\n- _old_.pdf [2]', files),
      '3 files fit:\n- 1\\. Reminder\\.pdf [1]\n- \\_old\\_\\.pdf [2]',
    );
    expect(
      keepNames('*Not read:* post/_old_.pdf', files),
      r'*Not read:* post\/\_old\_\.pdf',
    );
    expect(keepNames('two lines.pdf', files), r'two lines\.pdf');
    for (final String offer in <String>['Offer (2)', 'Offer [2]']) {
      expect(
        linkSources(keepNames('$offer _x_.pdf [1]', files), 2),
        '${offer.replaceAllMapped(RegExp(r'[()\[\]]'), (Match m) => '\\${m[0]}')}'
        r' \_x\_\.pdf [\[1\]](#source-1)',
      );
    }
    // Code shows each sign as it is, a backslash too.
    expect(keepNames('In `_old_.pdf`.', files), 'In `_old_.pdf`.');
    expect(keepNames('*In May* [1].', <KnowledgeFile>[]), '*In May* [1].');
  });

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
