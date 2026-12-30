import 'dart:async';

import 'package:anthology/Widgets/Chat/chat_entry.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge.dart'
    show AnyhowException;
import 'package:omni_accelerant/Pages/AiPlaygroundPage/language_models.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/playground_settings.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/playground_settings_store.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/text_client.dart';
import 'package:omni_accelerant/src/profiling/profiling_recorder.dart';
import 'package:omni_accelerant/src/rust/api/text.dart';

/// What the model thought; a Qwen3 told not to think sends an empty block of white space.
String _thought(TextEvent done) {
  final String thinking = done.thinking ?? '';
  return thinking.trim().isEmpty ? '' : thinking;
}

/// The figures a `done` event carries, as the chat widgets show them.
ChatFigures figuresOf(TextEvent done) => ChatFigures(
  completionTokens: done.completionTokens ?? 0,
  timeToFirstTokenMs: done.timeToFirstTokenMs ?? 0,
  decodeTokensPerSecond: done.decodeTokensPerSecond ?? 0,
  // A count without its text is still a count.
  thinkingChars: done.thinking != null && _thought(done).isEmpty
      ? 0
      : done.thinkingChars ?? 0,
  finish: switch (done.finishReason) {
    TextFinishReason.length => ChatFinish.length,
    TextFinishReason.cancelled => ChatFinish.cancelled,
    // The plain chat offers no tools, so a call ends the answer as stop does.
    TextFinishReason.stop ||
    TextFinishReason.toolCalls ||
    null => ChatFinish.stop,
  },
);

/// The saved settings could not be read or, while [saving], not be written; [detail] holds the store's own words.
typedef SettingsFailure = ({bool saving, String detail});

/// One conversation with a language model: its messages, the running answer and the settings it uses.
class AiPlaygroundController extends ChangeNotifier {
  AiPlaygroundController({TextClient? client, this.store})
    : client = client ?? DefaultTextClient(),
      _ownsClient = client == null;

  final TextClient client;

  /// A client a test hands in keeps its browser model; the default one goes with this controller.
  final bool _ownsClient;

  /// Null keeps the settings for this run only.
  final PlaygroundSettingsStore? store;
  PlaygroundSettings? _settings;

  /// The saved choice, and what a first start takes here before there is one; only the latter asks the core.
  PlaygroundSettings get settings => _settings ??=
      PlaygroundSettings.firstStart(localAvailable: client.localAvailable);

  set settings(PlaygroundSettings next) => _settings = next;

  /// The saved choice is on its way; a change made before it arrives would overwrite it.
  bool restoring = false;
  Future<void> _saved = Future<void>.value();

  /// Counts restores, so a form built before one rebuilds its fields from the restored values.
  int restored = 0;
  final List<ChatEntry> _messages = <ChatEntry>[];
  StreamSubscription<TextEvent>? _run;
  int _sentUs = 0;
  bool busy = false;

  /// The last failure without a kind, such as a panic in the core, cleared by the next message.
  String? error;

  /// Cleared by the next message, and a failed save by one that works.
  SettingsFailure? settingsFailure;

  /// The last failed turn, which the page words by its kind; cleared by the next message.
  TextFailure? failure;

  List<ChatEntry> get messages => List<ChatEntry>.unmodifiable(_messages);

  /// Takes the saved settings, keeping the key typed in this run; a broken store shows its error and keeps the defaults.
  Future<void> restore() async {
    restoring = true;
    try {
      final saved = await store?.load();
      if (saved != null) {
        _settings = saved.copyWith(apiKey: _settings?.apiKey);
        restored++;
      }
    } on Object catch (failure) {
      settingsFailure = (saving: false, detail: '$failure');
    }
    restoring = false;
    notifyListeners();
  }

  /// Applies [next] to the next message and saves it in order; [saved] completes once it is written.
  void updateSettings(PlaygroundSettings next) {
    settings = next;
    final target = store;
    if (target != null) {
      _saved = _saved
          .then((_) => target.save(next))
          .then(
            (_) {
              if (settingsFailure?.saving ?? false) {
                settingsFailure = null;
                notifyListeners();
              }
            },
            onError: (Object failure) {
              settingsFailure = (saving: true, detail: '$failure');
              notifyListeners();
            },
          );
    }
    notifyListeners();
  }

  /// Asks the server at [address] for its [model] from now on.
  void useServer(String address, String model) {
    // Like a restore, for the settings' own fields.
    restored++;
    updateSettings(
      settings.copyWith(
        kind: PlaygroundSourceKind.endpoint,
        baseUrl: address,
        model: model,
      ),
    );
  }

  /// Completes after every save started so far.
  Future<void> get saved => _saved;

  /// Sends [text] with the whole conversation before it; a second send waits for the running answer.
  void send(String text) {
    if (busy) return;
    final history = <TextMessage>[
      if (settings.systemPrompt.isNotEmpty)
        TextMessage(
          toolCalls: const <TextToolCall>[],
          role: 'system',
          content: settings.systemPrompt,
        ),
      for (final m in _messages)
        TextMessage(
          toolCalls: const <TextToolCall>[],
          role: m.role.name,
          content: m.text,
        ),
      TextMessage(
        toolCalls: const <TextToolCall>[],
        role: 'user',
        // A server's model keeps the thinking its owner chose.
        content: settings.kind == PlaygroundSourceKind.local
            ? questionFor(
                settings.answeringModel(browser: client.browser != null),
                text,
              )
            : text,
      ),
    ];
    _messages
      ..add(ChatEntry(role: ChatRole.user, text: text))
      ..add(
        const ChatEntry(role: ChatRole.assistant, text: '', streaming: true),
      );
    busy = true;
    if (profilingAvailable) _sentUs = ProfilingRecorder.instance.now();
    settingsFailure = null;
    error = null;
    failure = null;
    notifyListeners();
    _run = client
        .generate(settings, history)
        .listen(_onEvent, onError: _onError, onDone: _finish);
  }

  /// Ends the running answer after its current token.
  void stop() {
    if (busy) client.cancel();
  }

  void clear() {
    stop();
    _run?.cancel();
    _messages.clear();
    busy = false;
    settingsFailure = null;
    error = null;
    failure = null;
    notifyListeners();
  }

  void _onEvent(TextEvent event) {
    final last = _messages.last;
    switch (event.kind) {
      case TextEventKind.piece:
        _messages.last = last.copyWith(text: last.text + (event.text ?? ''));
      case TextEventKind.done:
        final ChatFigures figures = figuresOf(event);
        if (profilingAvailable) {
          ProfilingRecorder.instance.addAnswer(
            _sentUs,
            timeToFirstTokenMs: figures.timeToFirstTokenMs,
            tokens: figures.completionTokens,
            tokensPerSecond: figures.decodeTokensPerSecond,
          );
        }
        _messages.last = last.copyWith(
          streaming: false,
          figures: figures,
          thinking: _thought(event),
        );
      case TextEventKind.failed:
        failure = event.failure;
        _failed();
        return;
    }
    notifyListeners();
  }

  void _onError(Object failure) {
    // A panic has no kind: the page shows its text as it is.
    error = failure is AnyhowException ? failure.message : '$failure';
    _failed();
  }

  void _failed() {
    // A model that only thought may leave the white space around its thinking.
    if (_messages.isNotEmpty && _messages.last.text.trim().isEmpty) {
      _messages.removeLast();
    }
    _finish();
  }

  void _finish() {
    if (!busy) return;
    busy = false;
    final last = _messages.last;
    if (last.role == ChatRole.assistant && last.streaming) {
      _messages.last = last.copyWith(streaming: false);
    }
    notifyListeners();
  }

  @override
  void dispose() {
    stop();
    _run?.cancel();
    if (_ownsClient) client.browser?.dispose();
    super.dispose();
  }
}
