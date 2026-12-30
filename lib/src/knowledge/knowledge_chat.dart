import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:omni_accelerant/src/knowledge/knowledge_client.dart';
import 'package:omni_accelerant/src/rust/api/knowledge.dart';
import 'package:omni_accelerant/src/rust/api/text.dart';

/// A question about the files with what came back for it so far.
@immutable
class FileAnswer {
  const FileAnswer(
    this.question, {
    this.early = false,
    this.found,
    this.text = '',
    this.end,
    this.failure,
    this.running = true,
  });

  final String question;

  /// Asked while files still waited to be read, so the same question may find more later.
  final bool early;

  /// What the search found; the numbers in [text] count its places from 1.
  final KnowledgeFound? found;
  final String text;

  /// The last event of an answer that did not fail.
  final KnowledgeEvent? end;
  final KnowledgeFailure? failure;
  final bool running;

  bool get stopped => end?.finishReason == TextFinishReason.cancelled;

  /// Nothing fits, so no model was asked.
  bool get nothing => end != null && !stopped && end!.shown == 0;

  /// The model saw the places and wrote nothing.
  bool get silent => end != null && !stopped && !nothing && text.trim().isEmpty;

  /// The model wrote something and named no place it is from.
  bool get unproven =>
      end != null && !stopped && !nothing && !silent && end!.cited.isEmpty;

  /// This answer after [event].
  FileAnswer after(KnowledgeEvent event) => switch (event.kind) {
    KnowledgeEventKind.sources => FileAnswer(
      question,
      early: early,
      found: event.found,
      text: text,
    ),
    KnowledgeEventKind.piece => FileAnswer(
      question,
      early: early,
      found: found,
      text: '$text${event.text ?? ''}',
    ),
    KnowledgeEventKind.done => FileAnswer(
      question,
      early: early,
      found: found,
      text: text,
      end: event,
      running: false,
    ),
    KnowledgeEventKind.failed => failed(event.failure),
  };

  /// Ended by [failure]; what is there already stays.
  FileAnswer failed(KnowledgeFailure? failure) => FileAnswer(
    question,
    early: early,
    found: found,
    text: text,
    failure:
        failure ?? const KnowledgeFailure(kind: KnowledgeFailureKind.internal),
    running: false,
  );
}

/// The questions about the files and their answers, one at a time.
class KnowledgeChat extends ChangeNotifier {
  KnowledgeChat(this.client);

  final KnowledgeClient client;

  List<FileAnswer> get answers => List<FileAnswer>.unmodifiable(_answers);
  final List<FileAnswer> _answers = <FileAnswer>[];

  /// Why the model of the last [check] may not answer; null when it may, or while nobody knows.
  KnowledgeFailure? get refusal => _refusal;
  KnowledgeFailure? _refusal;
  TextSource? _checked;
  bool _gone = false;

  /// Asks whether [model] may see the files, once for each choice; no word of a question is sent.
  Future<void> check(TextSource model) async {
    if (model == _checked) return;
    _checked = model;
    KnowledgeFailure? refusal;
    try {
      await client.model(model);
    } on KnowledgeFailure catch (failure) {
      refusal = failure;
    }
    // Another model was chosen while this one was asked.
    if (_gone || model != _checked) return;
    _refusal = refusal;
    notifyListeners();
  }

  /// The model runs on another computer or in a cloud, where the files must not go.
  bool get elsewhere => _refusal?.kind == KnowledgeFailureKind.notThisComputer;

  StreamSubscription<KnowledgeEvent>? _running;
  bool get busy => _running != null;

  /// Asks the model on this computer; the last answer goes along, so "And when does it end?" works. It is [early] while
  /// files still wait to be read.
  void ask(String question, TextSource model, {bool early = false}) {
    if (busy) return;
    final KnowledgeTurn? before = _before();
    _answers.add(FileAnswer(question, early: early));
    _running = client
        .ask(
          KnowledgeQuestion(
            question: question,
            before: before,
            language: KnowledgeLanguage.auto,
          ),
          model,
        )
        .listen(
          (KnowledgeEvent event) => _put(_answers.last.after(event)),
          onError: (Object error) => _put(
            _answers.last.failed(error is KnowledgeFailure ? error : null),
          ),
          onDone: _ended,
        );
    notifyListeners();
  }

  KnowledgeTurn? _before() => switch (_answers.lastOrNull) {
    FileAnswer(:final String question, :final String text)
        when text.isNotEmpty =>
      KnowledgeTurn(question: question, answer: text),
    _ => null,
  };

  void _put(FileAnswer answer) {
    _answers.last = answer;
    notifyListeners();
  }

  void _ended() {
    _running = null;
    // A stream that closes without a last word would leave the page waiting for ever.
    if (_answers.lastOrNull case final FileAnswer last when last.running) {
      _answers.last = last.failed(null);
    }
    notifyListeners();
  }

  void stop() {
    if (busy) client.askStop();
  }

  void clear() {
    stop();
    unawaited(_running?.cancel());
    _running = null;
    _answers.clear();
    notifyListeners();
  }

  @override
  void dispose() {
    _gone = true;
    stop();
    unawaited(_running?.cancel());
    super.dispose();
  }
}
