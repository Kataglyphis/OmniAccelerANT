import 'dart:async';
import 'dart:convert';

import 'package:anthology/Widgets/Status/status_widgets.dart';
import 'package:anthology/Widgets/Chat/chat_panel.dart';
import 'package:anthology/l10n/anthology_localizations.dart';
import 'package:material_ui/material_ui.dart';

import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/Pages/StreamPage/observant_health.dart';
import 'package:omni_accelerant/utils/json_utils.dart';

/// ObservANT's answer to a POST: its status and body; `null` when none came.
typedef VisitQuestionPost = Future<({int status, String body})?> Function(
  String path,
  Map<String, Object> body, {
  Future<void>? cancel,
});

/// ObservANT's streamed answer: its status, whether the body is NDJSON lines, and its bytes as they come.
typedef VisitQuestionStream =
    Future<({int status, bool lines, Stream<List<int>> body})?> Function(
      String path,
      Map<String, Object> body, {
      Future<void>? cancel,
    });

/// Why the last question got no answer: the camera's own words, or none when it stayed silent.
@immutable
class VisitQuestionFailure {
  const VisitQuestionFailure(this.reason);

  /// `null` when no reply came at all.
  final String? reason;
}

String? _text(Object? value) => value is String ? value : null;

const String _approvePath = '/ask/approve';

/// An act `/ask`'s loop waits to have approved: `approval_needed`'s `run_id`, `call_id`, `name` and `arguments`.
@immutable
class VisitApproval {
  const VisitApproval({
    required this.runId,
    required this.callId,
    required this.name,
    required this.arguments,
  });

  final String runId;
  final String callId;
  final String name;

  /// The call's arguments as JSON text.
  final String arguments;

  /// `null` unless [json] names the run, the call and the act.
  static VisitApproval? parse(Object? json) {
    if (json is! Map) return null;
    final runId = _text(json['run_id']);
    final callId = _text(json['call_id']);
    final name = _text(json['name']);
    if (runId == null || callId == null || name == null) return null;
    final arguments = json['arguments'];
    return VisitApproval(
      runId: runId,
      callId: callId,
      name: name,
      arguments: arguments is String ? arguments : jsonEncode(arguments ?? {}),
    );
  }
}

/// Questions to ObservANT's `/ask` and `/summary`; it holds one conversation for the panel.
class VisitQuestionsController extends ChangeNotifier {
  VisitQuestionsController({
    required this.post,
    required this.language,
    this.stream,
    this.now = DateTime.now,
  });

  final VisitQuestionPost post;

  /// Where set, `/ask` shows its words as the camera decodes them; an ObservANT that answers whole still works.
  final VisitQuestionStream? stream;

  /// The app's language, which ObservANT asks the model to answer in; it takes `de` and `en`.
  /// The panel outlives a language change, so it sets this before each build.
  String language;

  /// The clock whose offset says which local day "today" is; a test sets its own.
  final DateTime Function() now;

  final List<ChatEntry> _messages = <ChatEntry>[];
  Completer<void>? _cancel;
  bool _disposed = false;

  List<ChatEntry> get messages => List<ChatEntry>.unmodifiable(_messages);
  bool get busy => _cancel != null;

  /// What the model was told for the last answer.
  String? facts;
  VisitQuestionFailure? failure;

  /// The act the camera's model waits on; [decide] answers it, a new question drops it.
  VisitApproval? approval;

  /// The last answer's `answered_by` (`local` or `endpoint`) and `model`.
  String? answeredBy;
  String? answeredModel;

  Map<String, Object> _context() => <String, Object>{
    'tz_offset_min': now().timeZoneOffset.inMinutes,
    if (language == 'de' || language == 'en') 'language': language,
  };

  /// Asks one question; ignored while another runs.
  Future<void> ask(String question) {
    final body = <String, Object>{'question': question, ..._context()};
    final streamed = stream;
    return streamed == null
        ? _run(question, '/ask', body, _readAnswer)
        : _runStreamed(question, '/ask', body, streamed);
  }

  /// Approves or denies [approval] under the user's turn [shown]; the run goes on as `/ask` would.
  Future<void> decide(String shown, {required bool approve, String? reason}) {
    final waiting = approval;
    if (waiting == null || busy) return Future<void>.value();
    final body = <String, Object>{
      'run_id': waiting.runId,
      'call_id': waiting.callId,
      'approve': approve,
      'reason': ?reason,
    };
    final streamed = stream;
    return streamed == null
        ? _run(shown, _approvePath, body, _readAnswer, held: waiting)
        : _runStreamed(shown, _approvePath, body, streamed, held: waiting);
  }

  String? _readAnswer(Map<String, dynamic> json) {
    facts = _text(json['facts']) ?? facts;
    return _text(json['answer']);
  }

  void _readWho(Map<String, dynamic>? json) {
    answeredBy = _text(json?['answered_by']);
    answeredModel = _text(json?['model']);
  }

  /// A 202: the loop waits on an act; the facts stay, the empty bubble goes.
  void _waits(String body) {
    final json = decodeJsonObject(body);
    final waiting = VisitApproval.parse(json?['approval_needed']);
    if (waiting == null) {
      failure = VisitQuestionFailure(body);
    } else {
      approval = waiting;
      facts = _text(json?['facts']) ?? facts;
    }
    _end(null);
  }

  /// Asks for today's summary under [title]; a day without visits gets no model's words.
  Future<void> summarise(String title, String noVisits) => _run(
    title,
    '/summary',
    _context(),
    (json) => json['summary'] == null ? noVisits : _text(json['summary']),
  );

  /// No answer, or a refusal. An approval that reached nobody, or a camera too busy for it, leaves [held] waiting; the
  /// camera takes a run off its list before it answers, so a call it no longer holds is a 409 and drops the card.
  void _unanswered(int? status, String? reason, VisitApproval? held) {
    failure = VisitQuestionFailure(reason);
    if (status == null || status == 503) approval = held;
    _end(null);
  }

  Future<void> _run(
    String shown,
    String path,
    Map<String, Object> body,
    String? Function(Map<String, dynamic> json) read, {
    VisitApproval? held,
  }) async {
    final cancel = _begin(shown, goesOn: path == _approvePath);
    if (cancel == null) return;
    final reply = await post(path, body, cancel: cancel.future);
    if (cancel.isCompleted) {
      _end(null);
    } else if (reply == null) {
      _unanswered(null, null, held);
    } else if (reply.status == 202) {
      _waits(reply.body);
    } else if (reply.status != 200) {
      _unanswered(reply.status, reply.body, held);
    } else {
      _answered(reply.body, read);
    }
  }

  /// The question and an empty, streaming bubble; `null` while another question runs.
  Completer<void>? _begin(String shown, {bool goesOn = false}) {
    if (busy) return null;
    final cancel = _cancel = Completer<void>();
    failure = null;
    approval = null;
    answeredBy = null;
    answeredModel = null;
    // The facts of an earlier answer say nothing about this one; an approval goes on with them.
    if (!goesOn) facts = null;
    _messages
      ..add(ChatEntry(role: ChatRole.user, text: shown))
      ..add(
        const ChatEntry(role: ChatRole.assistant, text: '', streaming: true),
      );
    notifyListeners();
    return cancel;
  }

  Future<void> _runStreamed(
    String shown,
    String path,
    Map<String, Object> body,
    VisitQuestionStream streamed, {
    VisitApproval? held,
  }) async {
    final cancel = _begin(shown, goesOn: path == _approvePath);
    if (cancel == null) return;
    final reply = await streamed(path, body, cancel: cancel.future);
    if (cancel.isCompleted) return _end(null);
    if (reply == null) return _unanswered(null, null, held);
    if (reply.status == 200 && reply.lines) {
      return _readLines(reply.body, cancel);
    }
    // A refusal, or an ObservANT that answers whole: the body is one text.
    final String text;
    try {
      text = await utf8.decodeStream(reply.body);
    } on Object {
      failure = const VisitQuestionFailure(null);
      return _end(null);
    }
    if (cancel.isCompleted) return _end(null);
    if (reply.status == 202) return _waits(text);
    if (reply.status != 200) return _unanswered(reply.status, text, held);
    _answered(text, _readAnswer);
  }

  /// `/ask`'s NDJSON: the facts, each piece into the open bubble, then `done`, `approval_needed` or `error`.
  Future<void> _readLines(
    Stream<List<int>> body,
    Completer<void> cancel,
  ) async {
    final answer = StringBuffer();
    var done = false;
    try {
      final lines = body
          .transform(utf8.decoder)
          .transform(const LineSplitter());
      await for (final line in lines) {
        if (cancel.isCompleted || line.trim().isEmpty) continue;
        final json = decodeJsonObject(line);
        if (json == null) continue;
        if (json.containsKey('error')) {
          failure = VisitQuestionFailure(_text(json['error']));
          return _end(null);
        }
        if (json.containsKey('approval_needed')) {
          approval = VisitApproval.parse(json['approval_needed']);
          if (approval == null) {
            failure = VisitQuestionFailure(line);
            return _end(null);
          }
          final said = answer.toString();
          return _end(said.trim().isEmpty ? null : said);
        }
        if (json.containsKey('done')) {
          final figures = json['done'];
          _readWho(figures is Map<String, dynamic> ? figures : null);
          done = true;
          break;
        }
        facts = _text(json['facts']) ?? facts;
        answer.write(_text(json['piece']) ?? '');
        _showSoFar(answer.toString());
      }
    } on Object {
      if (!cancel.isCompleted) failure = const VisitQuestionFailure(null);
      return _end(null);
    }
    if (cancel.isCompleted) return _end(null);
    if (!done) {
      failure = const VisitQuestionFailure('the camera broke off its answer');
      return _end(null);
    }
    if (answer.toString().trim().isEmpty) {
      failure = const VisitQuestionFailure('the model gave no answer');
      facts = null;
      return _end(null);
    }
    _end(answer.toString());
  }

  /// The open bubble with the words so far.
  void _showSoFar(String text) {
    if (_disposed) return;
    _messages
      ..removeLast()
      ..add(ChatEntry(role: ChatRole.assistant, text: text, streaming: true));
    notifyListeners();
  }

  void _answered(
    String body,
    String? Function(Map<String, dynamic> json) read,
  ) {
    final json = decodeJsonObject(body);
    final answer = json == null ? null : read(json);
    _readWho(json);
    if (answer == null) {
      failure = VisitQuestionFailure(body);
    } else if (answer.trim().isEmpty) {
      // A model that spent its budget thinking answers 200 with no text; an empty bubble would pass as an answer.
      failure = VisitQuestionFailure(
        'the model gave no answer (finish_reason: ${json?['finish_reason']})',
      );
      facts = null;
      _end(null);
      return;
    }
    _end(answer);
  }

  void _end(String? answer) {
    // The page was left while the camera still answered; a disposed notifier must not notify.
    if (_disposed) return;
    _cancel = null;
    _messages.removeLast();
    if (answer != null) {
      _messages.add(ChatEntry(role: ChatRole.assistant, text: answer));
    }
    notifyListeners();
  }

  /// Leaves the running answer: the closed connection cancels it on the camera.
  void stop() {
    final cancel = _cancel;
    if (cancel != null && !cancel.isCompleted) {
      cancel.complete();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// Offers questions about the visits when the camera's `/healthz` says a language model answers them.
class VisitQuestionsPanel extends StatefulWidget {
  const VisitQuestionsPanel({
    super.key,
    required this.fetchHealth,
    required this.post,
    this.stream,
    this.now = DateTime.now,
  });

  /// `/healthz`'s body, or `null` when it does not answer.
  final Future<String?> Function() fetchHealth;
  final VisitQuestionPost post;
  final VisitQuestionStream? stream;
  final DateTime Function() now;

  @override
  State<VisitQuestionsPanel> createState() => _VisitQuestionsPanelState();
}

class _VisitQuestionsPanelState extends State<VisitQuestionsPanel> {
  bool _available = false;
  bool _open = false;
  VisitQuestionsController? _controller;

  /// False while another tab of the bottom bar shows: go_router keeps this page alive behind it.
  bool _visible = true;

  @override
  void initState() {
    super.initState();
    unawaited(_probe());
  }

  Future<void> _probe() async {
    final body = await fetchOrNull(widget.fetchHealth);
    final answers = ObservantHealth.parse(body)?.answersQuestions ?? false;
    if (mounted && answers) {
      setState(() => _available = true);
    }
  }

  void _toggle() {
    _controller ??= VisitQuestionsController(
      post: widget.post,
      stream: widget.stream,
      language: Localizations.localeOf(context).languageCode,
      now: widget.now,
    )..addListener(_changed);
    setState(() => _open = !_open);
  }

  void _changed() => setState(() {});

  @override
  void dispose() {
    _controller?.stop();
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final visible = TickerMode.valuesOf(context).enabled;
    if (visible && !_visible && !_available) {
      // Back in view: a camera that had no language model at the first look may have one now.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          unawaited(_probe());
        }
      });
    }
    _visible = visible;
    if (!_available) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context)!;
    _controller?.language = Localizations.localeOf(context).languageCode;
    final button = TextButton.icon(
      onPressed: _toggle,
      icon: Icon(_open ? Icons.expand_less : Icons.question_answer_outlined),
      label: Text(l10n.visitQuestions),
    );
    final controller = _controller;
    if (!_open || controller == null) {
      return button;
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        button,
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: _QuestionsBody(controller: controller),
            ),
          ),
        ),
      ],
    );
  }
}

class _QuestionsBody extends StatelessWidget {
  const _QuestionsBody({required this.controller});

  final VisitQuestionsController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final failure = controller.failure;
    final facts = controller.facts;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Text(l10n.visitQuestionsHint, style: theme.textTheme.bodySmall),
        Align(
          alignment: Alignment.centerRight,
          child: OutlinedButton(
            onPressed: controller.busy
                ? null
                : () => unawaited(
                    controller.summarise(
                      l10n.visitQuestionsSummarise,
                      l10n.visitQuestionsNoVisits,
                    ),
                  ),
            child: Text(l10n.visitQuestionsSummarise),
          ),
        ),
        SizedBox(
          height: 320,
          child: ChatPanel(
            messages: controller.messages,
            busy: controller.busy,
            onSend: (text) => unawaited(controller.ask(text)),
            onStop: controller.stop,
          ),
        ),
        if (controller.approval case final VisitApproval waiting)
          _ApprovalCard(controller: controller, waiting: waiting),
        if (controller.answeredBy case final String by)
          Text(
            l10n.visitQuestionsAnsweredBy(switch (by) {
              'local' => l10n.visitQuestionsByLocal(
                controller.answeredModel ?? '?',
              ),
              'endpoint' => l10n.visitQuestionsByEndpoint(
                controller.answeredModel ?? '?',
              ),
              _ => by,
            }),
            key: const ValueKey<String>('visitAnsweredBy'),
            style: theme.textTheme.bodySmall,
          ),
        if (failure != null)
          StatusLine(
            tone: StatusTone.error,
            colorText: true,
            text: failure.reason == null
                ? l10n.visitQuestionsUnreachable
                : l10n.visitQuestionsFailed(failure.reason!),
          ),
        if (facts != null)
          ExpansionTile(
            title: Text(l10n.visitQuestionsFacts),
            children: [SelectableText(facts)],
          ),
      ],
    );
  }
}

/// The act the camera's model waits on, with Approve and Deny; nothing runs before Approve.
class _ApprovalCard extends StatelessWidget {
  const _ApprovalCard({required this.controller, required this.waiting});

  final VisitQuestionsController controller;
  final VisitApproval waiting;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final words = AnthologyLocalizations.of(context)!;
    void decide(bool approve) => unawaited(
      controller.decide(
        approve
            ? l10n.visitQuestionsApproved(waiting.name)
            : l10n.visitQuestionsDenied(waiting.name),
        approve: approve,
      ),
    );
    return Card(
      key: const ValueKey<String>('visitApproval'),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Text(l10n.visitQuestionsApproval(waiting.name, waiting.arguments)),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              children: [
                OutlinedButton(
                  key: const ValueKey<String>('visitDeny'),
                  onPressed: controller.busy ? null : () => decide(false),
                  child: Text(words.agentDeny),
                ),
                FilledButton(
                  key: const ValueKey<String>('visitApprove'),
                  onPressed: controller.busy ? null : () => decide(true),
                  child: Text(words.agentApprove),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
