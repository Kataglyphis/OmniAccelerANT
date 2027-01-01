import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show Listenable;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_chat.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_client.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_controller.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_figures.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_memory.dart';
import 'package:omni_accelerant/src/rust/api/knowledge.dart';
import 'package:omni_accelerant/src/rust/api/text.dart';
import 'package:omni_accelerant/src/storage/text_store.dart';

import 'support/rust_lib.dart';

class _Kept implements TextStore {
  String? words;

  @override
  Future<String?> read() async => words;

  @override
  Future<void> write(String text) async => words = text;
}

const String _answer = 'It ends on 31 May 2027 [1].';

/// It stands in no file.
const String _guess = 'It ends on 30 June 2028 [1].';

/// A model server on this computer that gives one of its [answers] after the other; [asked] keeps the chats, not the
/// questions about the model.
Future<HttpServer> _model(List<String> asked, List<String> answers) async {
  final HttpServer server = await HttpServer.bind(
    InternetAddress.loopbackIPv4,
    0,
  );
  server.listen((HttpRequest request) async {
    final String body = await utf8.decodeStream(request);
    if (request.uri.path.startsWith('/api/')) {
      request.response.statusCode = HttpStatus.notFound;
    } else {
      final String answer = answers[asked.length];
      asked.add(body);
      request.response.headers.contentType = ContentType(
        'text',
        'event-stream',
      );
      for (final (String piece, String? finish) in <(String, String?)>[
        (answer.substring(0, 11), null),
        (answer.substring(11), 'stop'),
      ]) {
        request.response.write(
          'data: ${jsonEncode(<String, Object?>{
            'choices': <Object?>[
              <String, Object?>{
                'delta': <String, Object?>{'content': piece},
                'finish_reason': finish,
              },
            ],
          })}\n\n',
        );
      }
      request.response.write('data: [DONE]\n\n');
    }
    await request.response.close();
  });
  return server;
}

/// Waits until [holds], which [changes] may make true.
Future<void> _until(Listenable changes, bool Function() holds) async {
  final Completer<void> done = Completer<void>();
  void look() {
    if (holds() && !done.isCompleted) done.complete();
  }

  changes.addListener(look);
  look();
  try {
    await done.future.timeout(const Duration(minutes: 1));
  } finally {
    changes.removeListener(look);
  }
}

/// OxidANT's index and search in the app process, over a folder of this test's own.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await initRustLibOnce();
  });

  test(
    'a folder is counted, read on request, and answers with its sources',
    () async {
      final Directory own = await Directory.systemTemp.createTemp('own-files');
      addTearDown(() async {
        try {
          await own.delete(recursive: true);
        } on FileSystemException {
          // Windows deletes no file that is open, and the index stays open as long as the app runs.
        }
      });
      final Directory papers = await Directory('${own.path}/Papers/mails')
          .create(recursive: true);
      final File contract = File('${own.path}/Papers/flat.txt');
      await contract.writeAsString(
        'The rental contract ends on 31 May 2027.\n',
      );
      final File mail = File('${papers.path}/heating.eml');
      await mail.writeAsString(
        'From: office@example.invalid\r\nSubject: Heating\r\n'
        'Date: Mon, 5 Jan 2026 10:00:00 +0100\r\n\r\nThe boiler was repaired.\r\n',
      );
      await File('${own.path}/Papers/garden.jpg').writeAsBytes(<int>[1, 2, 3]);

      final List<String> asked = <String>[];
      final HttpServer server = await _model(asked, <String>[_answer, _guess]);
      addTearDown(() => server.close(force: true));
      final TextSource model = TextSource(
        provider: 'cpu',
        baseUrl: 'http://127.0.0.1:${server.port}',
        model: 'scripted',
      );
      final _Kept kept = _Kept();
      final KnowledgeController reader = KnowledgeController(
        client: BridgeKnowledgeClient(
          dir: () async => '${own.path}/index',
          meaningServer: 'http://127.0.0.1:${server.port}',
        ),
        memory: KnowledgeMemoryStore(kept),
        tryAgainAfter: const Duration(seconds: 2),
      );

      await reader.show();
      expect(reader.sources, isEmpty);
      expect(Directory('${own.path}/index').existsSync(), isFalse);

      expect(await reader.add('${own.path}/Papers'), isNull);
      await _until(
        reader,
        () => reader.sources.singleOrNull?.lookedAtMs != null,
      );
      final KnowledgeSource counted = reader.sources.single;
      expect((counted.name, counted.approved), ('Papers', false));
      expect(reader.sources.filesIn(KnowledgeFileState.waiting), 2);
      expect(reader.sources.filesIn(KnowledgeFileState.later), 1);
      expect(
        reader.canAsk,
        isFalse,
        reason: 'nothing is read before the button',
      );
      expect(reader.freeBytes, greaterThan(0));

      expect(
        await reader.approve(
          counted.id,
          skip: const <String>[],
          apart: const <String>[],
        ),
        isNull,
      );
      // The core leaves files alone that changed a moment ago: they may still be on their way.
      await _until(reader, () => reader.triesAgain);
      expect(reader.leftAlone, 2);
      for (final File file in <File>[contract, mail]) {
        await file.setLastModified(DateTime(2026, 1, 5));
      }
      await _until(
        reader,
        () =>
            !reader.working &&
            reader.sources.filesIn(KnowledgeFileState.read) == 2,
      );
      expect(reader.failure, isNull);

      final KnowledgeChat chat = KnowledgeChat(reader.client);
      addTearDown(chat.dispose);
      await chat.check(model);
      expect(chat.refusal, isNull);
      bool sourcesFirst = false;
      chat
        ..addListener(() {
          final FileAnswer? last = chat.answers.lastOrNull;
          if (last?.found != null && last!.text.isEmpty) sourcesFirst = true;
        })
        ..ask('When does the rental contract end?', model);
      await _until(chat, () => !chat.busy);
      final FileAnswer answer = chat.answers.single;
      expect((answer.failure, answer.text), (null, _answer));
      expect(sourcesFirst, isTrue);
      expect(answer.end!.cited, <int>[1]);
      expect(answer.found!.places.first.file.path, 'flat.txt');
      expect(answer.found!.places.first.excerpt, contains('31 May 2027'));
      expect(asked.single, contains('31 May 2027'));
      expect(answer.unsure, isNull);
      final KnowledgeEvidence line = answer.end!.evidence.single;
      expect((line.place, answer.evidenceAt(0)), (1, line));
      expect(
        line.excerpt.substring(line.marks.single.start, line.marks.single.end),
        'The rental contract ends on 31 May 2027.',
      );

      chat
        ..clear()
        ..ask('When does the rental contract end?', model);
      await _until(chat, () => !chat.busy);
      final FileAnswer doubted = chat.answers.single;
      expect(doubted.unsure?.reason, KnowledgeUnsureReason.notInSources);
      expect(doubted.best, <int>{0});
      expect(doubted.end!.evidence, isEmpty);
      expect(doubted.text, contains('flat.txt [1]'));
      expect(doubted.text, isNot(contains('2028')));

      // Without the clearing it would be a follow-up, which searches with the words before it too.
      chat
        ..clear()
        ..ask('hamster?', model);
      await _until(chat, () => !chat.busy);
      expect(chat.answers.last.nothing, isTrue);
      expect(asked, hasLength(2), reason: 'without a place no model is asked');

      chat
        ..clear()
        ..ask('How many mails do I have?', null);
      await _until(chat, () => !chat.busy);
      final FileAnswer number = chat.answers.single;
      expect(number.failure, isNull);
      expect(number.text, contains('heating.eml [1]'));
      expect(number.found!.steps.single.kind, KnowledgeStepKind.count);
      expect((number.found!.counted, number.end!.shown), (1, 1));
      expect(asked, hasLength(2), reason: 'the core counts without a model');

      await chat.check(
        const TextSource(
          provider: 'cpu',
          baseUrl: 'https://example.invalid',
          model: 'far',
        ),
      );
      expect(chat.elsewhere, isTrue);

      expect(await reader.remove(counted.id), isNull);
      expect(reader.sources, isEmpty);
      expect(contract.existsSync(), isTrue);
      await reader.close();
      expect(kept.words, isNot(contains('Papers')));
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );
}
