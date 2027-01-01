import 'dart:async';
import 'dart:math' show max;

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
    this.modelless = false,
    this.found,
    this.text = '',
    this.end,
    this.failure,
    this.running = true,
  });

  final String question;

  /// Asked while files still waited to be read, so the same question may find more later.
  final bool early;

  /// Asked while no model was there; the core counts and lists without one.
  final bool modelless;

  /// What the search found; the numbers in [text] count its places from 1.
  final KnowledgeFound? found;
  final String text;

  /// The last event of an answer that did not fail.
  final KnowledgeEvent? end;
  final KnowledgeFailure? failure;
  final bool running;

  bool get stopped => end?.finishReason == TextFinishReason.cancelled;

  /// Nothing fits, so no model was asked.
  bool get nothing =>
      end != null && !stopped && end!.shown == 0 && text.trim().isEmpty;

  /// The model saw the places and wrote nothing.
  bool get silent => end != null && !stopped && !nothing && text.trim().isEmpty;

  /// The model wrote something and named no place it is from, and no line shows it either. Without a place the core wrote
  /// the answer itself.
  bool get unproven =>
      end != null &&
      !stopped &&
      !silent &&
      end!.shown > 0 &&
      end!.cited.isEmpty &&
      end!.evidence.isEmpty &&
      unsure == null;

  /// The model had no room for the rest. The words about a doubt are the core's own, and whole.
  bool get cut =>
      end?.finishReason == TextFinishReason.length && unsure == null;

  /// Why the answer is not certain; [text] then says so in place of what the model wrote.
  KnowledgeUnsure? get unsure => end?.unsure;

  /// The lines the answer comes from in the place at [index]; null where none is sure.
  KnowledgeEvidence? evidenceAt(int index) => end?.evidence
      .where((KnowledgeEvidence line) => line.place == index + 1)
      .firstOrNull;

  /// The places that fit best if the answer is not certain, the best first, by their index.
  Set<int> get best {
    final int places = found?.places.length ?? 0;
    return <int>{
      for (final int number in unsure?.places ?? const <int>[])
        if (number >= 1 && number <= places) number - 1,
    };
  }

  /// Every place as the page shows them: the [best] ones first, then the others as they came.
  List<int> get order => <int>{
    ...best,
    for (int index = 0; index < (found?.places.length ?? 0); index++) index,
  }.toList();

  /// Only a model on this computer can answer this, and there is none.
  bool get needsModel => switch (failure?.kind) {
    KnowledgeFailureKind.notThisComputer => true,
    KnowledgeFailureKind.model => modelless,
    _ => false,
  };

  /// Files that fit and were not read, without those the answer names: what it says is known once it has ended.
  List<KnowledgeFile> get unsaid =>
      running ? const <KnowledgeFile>[] : _untold(found?.unread);

  /// Files that hold orders to a model, without those the answer names.
  List<KnowledgeFile> get withheld => _untold(found?.withheld);

  List<KnowledgeFile> _untold(List<KnowledgeFile>? files) {
    if (files == null || files.isEmpty) return const <KnowledgeFile>[];
    final String told = _plain(text);
    return <KnowledgeFile>[
      for (final KnowledgeFile file in files)
        // Only a number or a list names a file without its folder.
        if (!told.contains(
          _plain(found!.counted == null ? file.path : nameOf(file.path)),
        ))
          file,
    ];
  }

  /// Files that fit by their name alone, without those in [unsaid].
  List<KnowledgeFile> get named {
    final KnowledgeFound? found = this.found;
    if (found == null) return const <KnowledgeFile>[];
    final Map<int, KnowledgeFile> files = <int, KnowledgeFile>{
      for (final KnowledgeFile file in found.byName) file.id: file,
      for (final KnowledgeFile file in found.unread) file.id: file,
    };
    for (final KnowledgePlace place in found.places) {
      files.remove(place.file.id);
    }
    for (final KnowledgeFile file in unsaid) {
      files.remove(file.id);
    }
    return <KnowledgeFile>[...files.values];
  }

  static final RegExp _signs = RegExp(r'[^\p{L}\p{N}]+', unicode: true);

  /// [text] as its words alone: the core changes brackets and other signs of a name before it writes it.
  static String _plain(String text) => ' ${text.replaceAll(_signs, ' ')} ';

  FileAnswer _now({
    KnowledgeFound? found,
    String? text,
    KnowledgeEvent? end,
    KnowledgeFailure? failure,
    bool running = true,
  }) => FileAnswer(
    question,
    early: early,
    modelless: modelless,
    found: found ?? this.found,
    text: text ?? this.text,
    end: end,
    failure: failure,
    running: running,
  );

  /// This answer after [event].
  FileAnswer after(KnowledgeEvent event) => switch (event.kind) {
    KnowledgeEventKind.sources => _now(found: event.found),
    KnowledgeEventKind.piece => _now(text: '$text${event.text ?? ''}'),
    KnowledgeEventKind.done => _now(
      end: event,
      text: event.unsure?.text,
      running: false,
    ),
    KnowledgeEventKind.failed => failed(event.failure),
  };

  /// Ended by [failure]; what is there already stays.
  FileAnswer failed(KnowledgeFailure? failure) => _now(
    failure:
        failure ?? const KnowledgeFailure(kind: KnowledgeFailureKind.internal),
    running: false,
  );
}

/// The questions about the files and their answers, one at a time.
class KnowledgeChat extends ChangeNotifier {
  KnowledgeChat(this.client, {this.searched});

  final KnowledgeClient client;

  /// Hears of each whole search why it knew words only; null if it did not.
  final void Function(KnowledgeFailure? wordsOnly)? searched;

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

  /// So many questions before the last one are enough for "And before that?".
  static const int _chain = 3;

  /// Loads nothing: the core refuses it as soon as a question needs a model.
  static const TextSource _nobody = TextSource(modelDir: '', provider: 'cpu');

  /// Asks the [model] on this computer, or without one only what the core counts and lists by itself. The conversation goes
  /// along, so "And when does it end?" works. It is [early] while files still wait to be read.
  void ask(String question, TextSource? model, {bool early = false}) {
    if (busy) return;
    final KnowledgeTurn? before = _before();
    _answers.add(FileAnswer(question, early: early, modelless: model == null));
    _running = client
        .ask(
          KnowledgeQuestion(
            question: question,
            before: before,
            language: KnowledgeLanguage.auto,
          ),
          model ?? _nobody,
        )
        .listen(
          (KnowledgeEvent event) {
            _put(_answers.last.after(event));
            // A first look and a count ask no model for the meaning.
            if (event.found case KnowledgeFound(
              preliminary: false,
              counted: null,
              :final KnowledgeFailure? wordsOnly,
            )) {
              searched?.call(wordsOnly);
            }
          },
          onError: (Object error) => _put(
            _answers.last.failed(error is KnowledgeFailure ? error : null),
          ),
          onDone: _ended,
        );
    notifyListeners();
  }

  /// The last answer with the questions before it. One that was stopped or failed is left out, as if nobody had asked.
  KnowledgeTurn? _before() {
    final List<FileAnswer> ended = <FileAnswer>[
      for (final FileAnswer answer in _answers)
        if (answer.end != null && !answer.stopped) answer,
    ];
    if (ended.isEmpty) return null;
    final FileAnswer last = ended.removeLast();
    return KnowledgeTurn(
      question: last.question,
      answer: last.text,
      earlier: <String>[
        for (final FileAnswer answer in ended.skip(
          max(0, ended.length - _chain),
        ))
          answer.question,
      ],
    );
  }

  void _put(FileAnswer answer) {
    // Whatever comes after its last word changes nothing in an answer.
    if (!_answers.last.running) return;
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
