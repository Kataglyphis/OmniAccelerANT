// The Stream page's questions against a fake ObservANT; the HTTP half is `observant_api_web_test.dart`.
import 'package:anthology/material_compatibility.dart';

import 'dart:async';
import 'dart:convert';

import 'package:anthology/l10n/anthology_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omni_accelerant/Pages/StreamPage/visit_questions.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';

typedef _Reply = ({int status, String body});

/// Records what the panel posted and answers from [replies] in turn.
class _Camera {
  _Camera(this.replies);

  final List<_Reply?> replies;
  final List<(String, Map<String, Object>)> posted =
      <(String, Map<String, Object>)>[];
  Completer<_Reply?>? held;
  Future<void>? lastCancel;

  Future<_Reply?> post(
    String path,
    Map<String, Object> body, {
    Future<void>? cancel,
  }) {
    posted.add((path, body));
    lastCancel = cancel;
    final waiting = held;
    return waiting != null
        ? waiting.future
        : Future<_Reply?>.value(replies.removeAt(0));
  }
}

_Reply _answer(String answer, String facts) => (
  status: 200,
  body: jsonEncode(<String, Object>{'answer': answer, 'facts': facts}),
);

final DateTime _now = DateTime(2026, 11, 4, 12);

VisitQuestionsController _controller(
  _Camera camera, {
  String language = 'en',
}) => VisitQuestionsController(
  post: camera.post,
  language: language,
  now: () => _now,
);

Future<void> _pump(
  WidgetTester tester,
  _Camera camera, {
  String? health = '{"ok":true,"ask":true}',
}) => tester.pumpWidget(
  MaterialApp(
    builder: anthologyMaterialBuilder,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      ...anthologyLocalizationsDelegates,
      AnthologyLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    locale: const Locale('en'),
    home: Scaffold(
      body: SingleChildScrollView(
        child: VisitQuestionsPanel(
          fetchHealth: () async => health,
          post: camera.post,
          now: () => _now,
        ),
      ),
    ),
  ),
);

/// A camera that answers `/ask` as NDJSON, one line per [send], when the test says.
class _StreamingCamera {
  _StreamingCamera({this.status = 200, this.lines = true});

  final int status;
  final bool lines;
  final StreamController<List<int>> chunks = StreamController<List<int>>();
  Future<void>? lastCancel;

  Future<({int status, bool lines, Stream<List<int>> body})?> stream(
    String path,
    Map<String, Object> body, {
    Future<void>? cancel,
  }) async {
    lastCancel = cancel;
    return (status: status, lines: lines, body: chunks.stream);
  }

  void send(Map<String, Object?> line) =>
      chunks.add(utf8.encode('${jsonEncode(line)}\n'));

  void say(String text) => chunks.add(utf8.encode(text));
}

VisitQuestionsController _streamed(_StreamingCamera camera) =>
    VisitQuestionsController(
      post: _Camera(<_Reply?>[]).post,
      stream: camera.stream,
      language: 'en',
      now: () => _now,
    );

void main() {
  _approvalTests();
  group('VisitQuestionsController', () {
    test(
      'a question reaches /ask with the local offset and language',
      () async {
        final camera = _Camera(<_Reply?>[_answer('Twice.', '2 visits')]);
        final controller = _controller(camera, language: 'de');
        await controller.ask('How often?');
        final (path, body) = camera.posted.single;
        expect(path, '/ask');
        expect(body['question'], 'How often?');
        expect(body['tz_offset_min'], _now.timeZoneOffset.inMinutes);
        expect(body['language'], 'de');
        expect(controller.messages.map((m) => m.text), <String>[
          'How often?',
          'Twice.',
        ]);
        expect(controller.facts, '2 visits');
        expect(controller.failure, isNull);
        expect(controller.busy, isFalse);
      },
    );

    test('a language ObservANT does not take is left out', () async {
      final camera = _Camera(<_Reply?>[_answer('Yes.', 'f')]);
      await _controller(camera, language: 'fr').ask('Oui?');
      expect(camera.posted.single.$2.containsKey('language'), isFalse);
    });

    test('a refusal shows the camera\'s own words and no answer', () async {
      final camera = _Camera(<_Reply?>[
        (status: 502, body: 'generation failed: out of memory'),
      ]);
      final controller = _controller(camera);
      await controller.ask('How often?');
      expect(controller.failure?.reason, contains('out of memory'));
      expect(controller.messages.map((m) => m.text), <String>['How often?']);
    });

    test('no reply is its own failure', () async {
      final controller = _controller(_Camera(<_Reply?>[null]));
      await controller.ask('How often?');
      expect(controller.failure, isNotNull);
      expect(controller.failure?.reason, isNull);
    });

    test(
      'an answer that is no answer is a failure, not an empty message',
      () async {
        for (final body in <String>['not json', '{"answer":5}', '[]']) {
          final camera = _Camera(<_Reply?>[(status: 200, body: body)]);
          final controller = _controller(camera);
          await controller.ask('How often?');
          expect(controller.failure?.reason, body);
          expect(controller.messages, hasLength(1));
        }
      },
    );

    test(
      'a summary posts to /summary and an empty day reads as none',
      () async {
        final camera = _Camera(<_Reply?>[
          (status: 200, body: '{"visits":2,"summary":"Two short visits."}'),
          (status: 200, body: '{"visits":0,"summary":null}'),
        ]);
        final controller = _controller(camera);
        await controller.summarise('Summarise today', 'No visits today.');
        await controller.summarise('Summarise today', 'No visits today.');
        expect(camera.posted.first.$1, '/summary');
        expect(camera.posted.first.$2.containsKey('question'), isFalse);
        expect(controller.messages.map((m) => m.text), <String>[
          'Summarise today',
          'Two short visits.',
          'Summarise today',
          'No visits today.',
        ]);
      },
    );

    test('one question at a time, and stop leaves the running one', () async {
      final camera = _Camera(<_Reply?>[])..held = Completer<_Reply?>();
      final controller = _controller(camera);
      final first = controller.ask('one');
      expect(controller.busy, isTrue);
      expect(controller.messages.last.streaming, isTrue);
      await controller.ask('two');
      expect(camera.posted, hasLength(1));
      var cancelled = false;
      unawaited(camera.lastCancel!.then((_) => cancelled = true));
      controller.stop();
      await Future<void>.delayed(Duration.zero);
      expect(cancelled, isTrue);
      camera.held!.complete(null);
      await first;
      expect(controller.busy, isFalse);
      expect(controller.failure, isNull);
      expect(controller.messages.map((m) => m.text), <String>['one']);
      controller.stop();
    });
  });

  group('VisitQuestionsController after an answer', () {
    test('the facts of one answer do not stay beside the next', () async {
      final camera = _Camera(<_Reply?>[
        _answer('Twice.', 'Two visits today.'),
        (status: 200, body: jsonEncode(<String, Object?>{'summary': 'Quiet.'})),
        _answer('Once.', 'One visit today.'),
        (status: 502, body: 'the endpoint is down'),
      ]);
      final controller = _controller(camera);
      await controller.ask('How often?');
      expect(controller.facts, 'Two visits today.');
      await controller.summarise('Summarise today', 'No visits.');
      expect(controller.facts, isNull);
      await controller.ask('And now?');
      expect(controller.facts, 'One visit today.');
      await controller.ask('Again?');
      expect(controller.facts, isNull);
      expect(controller.failure!.reason, 'the endpoint is down');
    });

    test('an empty answer is a failure that names why, not a bubble', () async {
      final camera = _Camera(<_Reply?>[
        (
          status: 200,
          body: jsonEncode(<String, Object>{
            'answer': '  ',
            'facts': 'Two visits today.',
            'finish_reason': 'length',
          }),
        ),
      ]);
      final controller = _controller(camera);
      await controller.ask('How often?');
      expect(controller.messages.map((m) => m.text), <String>['How often?']);
      expect(controller.failure!.reason, contains('finish_reason: length'));
      expect(controller.facts, isNull);
    });

    test(
      'an answer that comes after the page was left notifies nobody',
      () async {
        final camera = _Camera(<_Reply?>[])..held = Completer<_Reply?>();
        final controller = _controller(camera);
        final asked = controller.ask('one');
        controller
          ..stop()
          ..dispose();
        camera.held!.complete(_answer('Late.', 'facts'));
        // A notify on the disposed controller would throw here.
        await asked;
      },
    );
  });

  group('VisitQuestionsPanel', () {
    testWidgets('a language change reaches the next question', (tester) async {
      final camera = _Camera(<_Reply?>[
        _answer('Twice.', 'f'),
        _answer('Zweimal.', 'f'),
      ]);
      Widget app(Locale locale) => MaterialApp(
        builder: anthologyMaterialBuilder,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...anthologyLocalizationsDelegates,
          AnthologyLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        locale: locale,
        home: Scaffold(
          body: SingleChildScrollView(
            child: VisitQuestionsPanel(
              fetchHealth: () async => '{"ok":true,"ask":true}',
              post: camera.post,
              now: () => _now,
            ),
          ),
        ),
      );
      await tester.pumpWidget(app(const Locale('en')));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(TextButton));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'How often?');
      await tester.pump();
      await tester.tap(find.byTooltip('Send'));
      await tester.pumpAndSettle();
      expect(camera.posted.last.$2['language'], 'en');

      // The same panel, as the app keeps it across a language change.
      await tester.pumpWidget(app(const Locale('de')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Wie oft?');
      await tester.pump();
      await tester.tap(find.byType(IconButton).last);
      await tester.pumpAndSettle();
      expect(camera.posted.last.$2['language'], 'de');
    });

    for (final (name, health) in <(String, String?)>[
      ('says no model answers', '{"ok":true,"ask":false}'),
      ('predates questions', '{"ok":true}'),
      ('does not answer', null),
    ]) {
      testWidgets('offers nothing when the camera $name', (tester) async {
        await _pump(tester, _Camera(<_Reply?>[]), health: health);
        await tester.pumpAndSettle();
        expect(find.text('Ask about the visits'), findsNothing);
      });
    }

    testWidgets(
      'asks again when the page shows, so a model that came later is offered',
      (tester) async {
        var answers = false;
        var probes = 0;
        Widget app({required bool shown}) => MaterialApp(
          builder: anthologyMaterialBuilder,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...anthologyLocalizationsDelegates,
            AnthologyLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: Scaffold(
            body: TickerMode(
              enabled: shown,
              child: VisitQuestionsPanel(
                fetchHealth: () async {
                  probes++;
                  return '{"ok":true,"ask":$answers}';
                },
                post: _Camera(<_Reply?>[]).post,
                now: () => _now,
              ),
            ),
          ),
        );
        await tester.pumpWidget(app(shown: true));
        await tester.pumpAndSettle();
        expect(
          (probes, find.text('Ask about the visits').evaluate().length),
          (1, 0),
        );
        // Another tab of the bottom bar shows, the camera gets its model, and the page comes back.
        await tester.pumpWidget(app(shown: false));
        await tester.pumpAndSettle();
        answers = true;
        expect(probes, 1);
        await tester.pumpWidget(app(shown: true));
        await tester.pumpAndSettle();
        expect(probes, 2);
        expect(find.text('Ask about the visits'), findsOneWidget);
        // Once it is offered, coming back asks no more.
        await tester.pumpWidget(app(shown: false));
        await tester.pumpWidget(app(shown: true));
        await tester.pumpAndSettle();
        expect(probes, 2);
      },
    );

    testWidgets('asks, answers and shows what the model was told', (
      tester,
    ) async {
      final camera = _Camera(<_Reply?>[_answer('Twice.', 'Two visits today.')]);
      await _pump(tester, camera);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ask about the visits'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('A language model can be wrong'),
        findsOneWidget,
      );
      await tester.enterText(find.byType(TextField), 'How often?');
      await tester.pump();
      await tester.tap(find.byTooltip('Send'));
      await tester.pumpAndSettle();
      expect(camera.posted.single.$1, '/ask');
      expect(find.text('Twice.', findRichText: true), findsOneWidget);
      await tester.tap(find.text('What the model was told'));
      await tester.pumpAndSettle();
      expect(find.text('Two visits today.'), findsOneWidget);
    });

    testWidgets('shows the camera\'s refusal', (tester) async {
      final camera = _Camera(<_Reply?>[
        (status: 503, body: 'still answering another question'),
      ]);
      await _pump(tester, camera);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ask about the visits'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Summarise today'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('still answering another question'),
        findsOneWidget,
      );
    });
  });

  group('a streamed answer', () {
    test(
      'the facts and each piece show as they come, then the answer stands',
      () async {
        final camera = _StreamingCamera();
        final questions = _streamed(camera);
        final asked = questions.ask('How often?');
        await pumpEventQueue();
        camera
          ..send(<String, Object?>{'facts': '1 visits'})
          ..send(<String, Object?>{'piece': 'Twice '});
        await pumpEventQueue();
        expect(questions.facts, '1 visits');
        expect(questions.messages.last.text, 'Twice ');
        expect(questions.messages.last.streaming, isTrue);
        camera
          ..send(<String, Object?>{'piece': 'a day.'})
          ..send(<String, Object?>{
            'done': <String, Object?>{'finish_reason': 'stop'},
          });
        await camera.chunks.close();
        await asked;
        expect(questions.messages.last.text, 'Twice a day.');
        expect(questions.messages.last.streaming, isFalse);
        expect(questions.failure, isNull);
        expect(questions.busy, isFalse);
      },
    );

    test('an error line is a failure in the camera\'s words', () async {
      final camera = _StreamingCamera();
      final questions = _streamed(camera);
      final asked = questions.ask('hi');
      await pumpEventQueue();
      camera
        ..send(<String, Object?>{'piece': 'Half'})
        ..send(<String, Object?>{
          'error': 'the model took too long',
          'status': 504,
        });
      await camera.chunks.close();
      await asked;
      expect(questions.failure?.reason, 'the model took too long');
      expect(questions.messages.map((m) => m.text), <String>['hi']);
    });

    test('a refusal before the stream keeps its words', () async {
      final camera = _StreamingCamera(status: 503, lines: false);
      final questions = _streamed(camera);
      final asked = questions.ask('hi');
      await pumpEventQueue();
      camera.say('still answering another question');
      await camera.chunks.close();
      await asked;
      expect(questions.failure?.reason, 'still answering another question');
    });

    test('an ObservANT that answers whole is read as before', () async {
      final camera = _StreamingCamera(lines: false);
      final questions = _streamed(camera);
      final asked = questions.ask('hi');
      await pumpEventQueue();
      camera.say(_answer('Twice.', 'facts').body);
      await camera.chunks.close();
      await asked;
      expect(questions.messages.last.text, 'Twice.');
      expect(questions.facts, 'facts');
    });

    test('a stream that ends without done is a failure', () async {
      final camera = _StreamingCamera();
      final questions = _streamed(camera);
      final asked = questions.ask('hi');
      await pumpEventQueue();
      camera.send(<String, Object?>{'piece': 'Half'});
      await camera.chunks.close();
      await asked;
      expect(questions.failure?.reason, 'the camera broke off its answer');
    });

    test('stop leaves a stream and drops its bubble', () async {
      final camera = _StreamingCamera();
      final questions = _streamed(camera);
      final asked = questions.ask('hi');
      await pumpEventQueue();
      camera.send(<String, Object?>{'piece': 'Half'});
      await pumpEventQueue();
      questions.stop();
      await camera.lastCancel;
      camera.send(<String, Object?>{'piece': ' more'});
      await camera.chunks.close();
      await asked;
      expect(questions.failure, isNull);
      expect(questions.messages.map((m) => m.text), <String>['hi']);
    });
  });
}

/// A camera that streams each `/ask` or `/ask/approve` from its own lines, and records what was asked.
class _LinesCamera {
  _LinesCamera(this.replies);

  /// `null` is a request that got no reply.
  final List<List<Map<String, Object?>>?> replies;
  final List<(String, Map<String, Object>)> asked =
      <(String, Map<String, Object>)>[];

  Future<({int status, bool lines, Stream<List<int>> body})?> stream(
    String path,
    Map<String, Object> body, {
    Future<void>? cancel,
  }) async {
    asked.add((path, body));
    final lines = replies.removeAt(0);
    if (lines == null) return null;
    return (
      status: 200,
      lines: true,
      body: Stream<List<int>>.fromIterable(<List<int>>[
        for (final line in lines) utf8.encode('${jsonEncode(line)}\n'),
      ]),
    );
  }
}

const Map<String, Object?> _waiting = <String, Object?>{
  'run_id': 'r1',
  'call_id': 'c1',
  'name': 'set_observant_settings',
  'arguments': '{"rotate":90}',
};

final _Reply _asksToTurn = (
  status: 202,
  body: jsonEncode(<String, Object?>{'approval_needed': _waiting}),
);

void _approvalTests() {
  group("/ask's act and who answered", () {
    test('a 202 waits for the act; Approve goes on with its run and names the endpoint', () async {
      final camera = _Camera(<_Reply?>[
        (
          status: 202,
          body: jsonEncode(<String, Object?>{
            'approval_needed': _waiting,
            'facts': '2 visits',
          }),
        ),
        (
          status: 200,
          body: jsonEncode(<String, Object?>{
            'answer': 'Turned.',
            'answered_by': 'endpoint',
            'model': 'qwen3',
          }),
        ),
      ]);
      final questions = _controller(camera);
      await questions.ask('Turn it');
      expect(
        (questions.approval?.name, questions.approval?.arguments),
        ('set_observant_settings', '{"rotate":90}'),
      );
      expect((questions.failure, questions.facts), (null, '2 visits'));
      expect(questions.messages.map((m) => m.text), <String>['Turn it']);
      await questions.decide('Approved', approve: true);
      final (path, body) = camera.posted.last;
      expect(path, '/ask/approve');
      expect(body, <String, Object>{
        'run_id': 'r1',
        'call_id': 'c1',
        'approve': true,
      });
      expect(questions.messages.map((m) => m.text), <String>[
        'Turn it',
        'Approved',
        'Turned.',
      ]);
      expect(
        (questions.approval, questions.answeredBy, questions.answeredModel),
        (null, 'endpoint', 'qwen3'),
      );
      expect(
        questions.facts,
        '2 visits',
        reason: 'the run goes on with its facts',
      );
    });

    test('a streamed approval_needed waits; Deny sends the reason and the done line names the model', () async {
      final camera = _LinesCamera(<List<Map<String, Object?>>>[
        <Map<String, Object?>>[
          <String, Object?>{'facts': '1 visit'},
          <String, Object?>{'approval_needed': _waiting},
        ],
        <Map<String, Object?>>[
          <String, Object?>{'piece': 'Left as it is.'},
          <String, Object?>{
            'done': <String, Object?>{
              'answered_by': 'local',
              'model': 'qwen3_0_6b-cpu',
            },
          },
        ],
      ]);
      final questions = VisitQuestionsController(
        post: _Camera(<_Reply?>[]).post,
        stream: camera.stream,
        language: 'en',
        now: () => _now,
      );
      await questions.ask('Turn it');
      expect((questions.approval?.callId, questions.failure), ('c1', null));
      await questions.decide('Denied', approve: false, reason: 'keep it');
      expect(camera.asked.last.$1, '/ask/approve');
      expect(camera.asked.last.$2, <String, Object>{
        'run_id': 'r1',
        'call_id': 'c1',
        'approve': false,
        'reason': 'keep it',
      });
      expect(questions.messages.last.text, 'Left as it is.');
      expect(
        (questions.answeredBy, questions.answeredModel),
        ('local', 'qwen3_0_6b-cpu'),
      );
      await questions.decide('again', approve: true);
      expect(camera.asked.length, 2, reason: 'no act waits any more');
    });

    test('an approval that got no reply keeps the act waiting', () async {
      final camera = _Camera(<_Reply?>[
        _asksToTurn,
        null,
        _answer('Turned.', '2 visits'),
      ]);
      final questions = _controller(camera);
      await questions.ask('Turn it');
      await questions.decide('Approved', approve: true);
      expect(questions.failure, isNotNull);
      expect(questions.approval?.callId, 'c1');
      await questions.decide('Approved again', approve: true);
      expect(camera.posted.last.$2['call_id'], 'c1');
      expect((questions.approval, questions.failure), (null, null));
      expect(questions.messages.last.text, 'Turned.');
    });

    test(
      'a busy camera keeps the act; a call it no longer holds drops it',
      () async {
        final camera = _Camera(<_Reply?>[
          _asksToTurn,
          (status: 503, body: 'still answering another question'),
          (status: 409, body: 'no question waits for that call'),
          _asksToTurn,
          (status: 502, body: 'the model gave no answer'),
        ]);
        final questions = _controller(camera);
        await questions.ask('Turn it');
        await questions.decide('Approved', approve: true);
        expect(questions.approval?.callId, 'c1');
        await questions.decide('Approved', approve: true);
        expect(questions.approval, isNull);
        expect(questions.failure?.reason, 'no question waits for that call');
        // The camera takes a run off its list before it answers: any other refusal has used it up.
        await questions.ask('Turn it');
        await questions.decide('Denied', approve: false);
        expect(questions.approval, isNull);
      },
    );

    test(
      'a streamed approval that got no reply keeps the act waiting',
      () async {
        final camera = _LinesCamera(<List<Map<String, Object?>>?>[
          <Map<String, Object?>>[
            <String, Object?>{'approval_needed': _waiting},
          ],
          null,
        ]);
        final questions = VisitQuestionsController(
          post: _Camera(<_Reply?>[]).post,
          stream: camera.stream,
          language: 'en',
          now: () => _now,
        );
        await questions.ask('Turn it');
        await questions.decide('Approved', approve: true);
        expect(questions.approval?.callId, 'c1');
      },
    );

    testWidgets('the card stays when the camera cannot be reached', (
      tester,
    ) async {
      final camera = _Camera(<_Reply?>[_asksToTurn, null]);
      await _pump(tester, camera);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ask about the visits'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Turn it');
      await tester.pump();
      await tester.tap(find.byTooltip('Send'));
      await tester.pumpAndSettle();
      final approve = find.byKey(const ValueKey<String>('visitApprove'));
      await tester.ensureVisible(approve);
      await tester.tap(approve);
      await tester.pumpAndSettle();
      expect(camera.posted.length, 2);
      expect(approve, findsOneWidget);
    });

    testWidgets(
      'the panel shows the act with Approve and Deny, then who answered',
      (tester) async {
        final camera = _Camera(<_Reply?>[
          (
            status: 202,
            body: jsonEncode(<String, Object?>{'approval_needed': _waiting}),
          ),
          (
            status: 200,
            body: jsonEncode(<String, Object?>{
              'answer': 'Turned.',
              'answered_by': 'endpoint',
              'model': 'm',
            }),
          ),
        ]);
        await _pump(tester, camera);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Ask about the visits'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'Turn it');
        await tester.pump();
        await tester.tap(find.byTooltip('Send'));
        await tester.pumpAndSettle();
        expect(
          find.text(
            'The camera\'s model asks to run set_observant_settings with {"rotate":90}.',
          ),
          findsOneWidget,
        );
        expect(
          camera.posted.length,
          1,
          reason: 'nothing is approved before the tap',
        );
        await tester.ensureVisible(
          find.byKey(const ValueKey<String>('visitApprove')),
        );
        await tester.tap(find.byKey(const ValueKey<String>('visitApprove')));
        await tester.pumpAndSettle();
        expect(camera.posted.last.$1, '/ask/approve');
        expect(
          find.byKey(const ValueKey<String>('visitApproval')),
          findsNothing,
        );
        expect(
          find.text("Answered by the camera's endpoint (m)"),
          findsOneWidget,
        );
      },
    );
  });
}
