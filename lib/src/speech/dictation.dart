import 'dart:async';
import 'dart:ui' show AppExitResponse;

import 'package:anthology/Widgets/Chat/chat_input.dart' show ChatDraft;
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_rust_bridge/flutter_rust_bridge.dart'
    show AnyhowException;

import 'package:omni_accelerant/src/inference/native_speech_to_text.dart';
import 'package:omni_accelerant/src/rust/api/text_models.dart';
import 'package:omni_accelerant/src/speech/speech_clip.dart';
import 'package:omni_accelerant/src/speech/speech_clip_file.dart';
import 'package:omni_accelerant/src/speech/speech_engine.dart';

/// What the microphone of the text field does, or why it cannot. The page has a sentence for each that [tells].
enum DictationState {
  idle,
  starting,
  listening,
  writing,

  /// The speech model is not on this computer yet; the person decides about the download.
  modelMissing,
  modelComing,
  modelFailed,
  modelReady,
  nothingHeard,
  noMicrophone,
  notAllowed,

  /// A program that records is not installed.
  noProgram,
  failed;

  /// Whether a press on the microphone has to wait.
  bool get busy => this == starting || this == writing || this == modelComing;

  /// Whether there is something to say above the field.
  bool get tells => this != idle && this != starting;
}

/// Speaking instead of typing: a press records, the next one puts the words into [draft]. It sends nothing.
class Dictation extends ChangeNotifier {
  Dictation({
    required this.draft,
    this.engine = const RustSpeechEngine(),
    this.newRecorder = RecordPackageClipRecorder.new,
  }) : _text = draft.text.text {
    draft.text.addListener(_typed);
    _exit = AppLifecycleListener(onExitRequested: _discard);
  }

  /// So long a microphone listens; one that somebody forgot must not go on for hours.
  static const Duration longest = Duration(minutes: 5);

  final ChatDraft draft;
  final SpeechEngine engine;

  /// Made on the first press, so nothing touches the sound before.
  final SpeechClipRecorder Function() newRecorder;

  /// How many microphone buttons the page shows now.
  int buttons = 0;

  DictationState get state => _state;
  DictationState _state = DictationState.idle;

  /// The technical side of a failure.
  String? detail;

  /// How a download failed; null for one the core has no kind for.
  TextModelFailureKind? downloadFailure;

  /// How much of the model is here.
  int fetched = 0;

  late final AppLifecycleListener _exit;
  SpeechClipRecorder? _recorder;
  StreamSubscription<TextModelEvent>? _download;
  Timer? _limit;

  /// The clip the core reads now.
  String? _clip;
  SpeechClipFailure? _lostEarly;
  String _text;
  bool _wanted = true;
  bool _disposed = false;

  /// The microphone button: the first press listens, the second one writes down.
  Future<void> press() async {
    if (_state == DictationState.listening) return finish();
    if (_state.busy) return;
    _wanted = true;
    _lostEarly = null;
    try {
      if (!engine.installed) return _go(DictationState.modelMissing);
      _go(DictationState.starting);
      _go(await _listen());
    } on SpeechClipFailure catch (failure) {
      _go(_why(failure), failure.detail);
    } on Object catch (e) {
      _go(DictationState.failed, _words(e));
    } finally {
      if (_disposed) await _close();
    }
  }

  Future<DictationState> _listen() async {
    final SpeechClipRecorder recorder = _recorder ??= newRecorder()
      ..whenLost(_lost);
    if (!await recorder.hasPermission()) return DictationState.notAllowed;
    if (_disposed) return DictationState.idle;
    await recorder.start();
    if (_lostEarly case final SpeechClipFailure failure) {
      await recorder.cancel();
      throw failure;
    }
    if (_wanted) return DictationState.listening;
    await recorder.cancel();
    return DictationState.idle;
  }

  /// Ends the clip and writes it down; a page that goes out of sight does it, too, so nothing listens unseen.
  Future<void> finish([SpeechClipFailure? lost]) async {
    if (_state == DictationState.starting) _wanted = false;
    if (_disposed || _state != DictationState.listening) return;
    _go(DictationState.writing);
    DictationState next = lost == null ? DictationState.idle : _why(lost);
    String? why = lost?.detail;
    try {
      final String? clip = _clip = await _recorder!.stop();
      final String words = clip == null
          ? ''
          : (await engine.transcribe(clip)).trim();
      if (_disposed) return;
      if (words.isNotEmpty) {
        draft.insert(words);
      } else if (lost == null) {
        next = clip == null
            ? DictationState.noMicrophone
            : DictationState.nothingHeard;
      }
    } on Object catch (e) {
      if (lost == null) (next, why) = (DictationState.failed, _words(e));
    }
    _clip = null;
    _go(next, why);
  }

  /// Fetches the speech model, once the person has seen its size.
  void fetchModel() {
    if (_state.busy || _state == DictationState.listening) return;
    fetched = 0;
    downloadFailure = null;
    _go(DictationState.modelComing);
    _download = engine.download().listen(
      (TextModelEvent event) {
        switch (event.kind) {
          case TextModelEventKind.progress:
            fetched = event.bytes.toInt();
            notifyListeners();
          case TextModelEventKind.done:
            _fetched(DictationState.modelReady);
          case TextModelEventKind.failed:
            _fetchFailed(event.failure);
        }
      },
      onError: (Object e) => _fetched(DictationState.modelFailed, _words(e)),
      onDone: () => _fetched(DictationState.modelFailed),
    );
  }

  void stopFetching() => engine.stopDownload();

  /// The person does not want what the page offers.
  void dismiss() {
    if (!_state.busy) _go(DictationState.idle);
  }

  /// The app closes: no recording of a voice stays behind.
  Future<AppExitResponse> _discard() async {
    if (_state == DictationState.listening) await _recorder?.cancel();
    if (_clip case final String clip) await deleteSpeechClip(clip);
    return AppExitResponse.exit;
  }

  void _fetchFailed(TextModelFailure? failure) {
    if (failure?.kind == TextModelFailureKind.cancelled) {
      return _fetched(DictationState.modelMissing);
    }
    downloadFailure = failure?.kind;
    _fetched(DictationState.modelFailed, failure?.message);
  }

  void _fetched(DictationState next, [String? why]) {
    if (_state == DictationState.modelComing) _go(next, why);
  }

  void _lost(SpeechClipFailure failure) {
    _lostEarly = failure;
    if (_state == DictationState.listening) unawaited(finish(failure));
  }

  /// Whoever types goes on without the microphone, so its last word goes.
  void _typed() {
    final String now = draft.text.text;
    if (now == _text) return;
    _text = now;
    if (_state.tells && !_state.busy && _state != DictationState.listening) {
      _go(DictationState.idle);
    }
  }

  void _go(DictationState next, [String? why]) {
    if (_disposed) return;
    _state = next;
    detail = why;
    _limit?.cancel();
    _limit = next == DictationState.listening ? Timer(longest, finish) : null;
    notifyListeners();
  }

  static DictationState _why(SpeechClipFailure failure) =>
      switch (failure.trouble) {
        SpeechClipTrouble.noMicrophone => DictationState.noMicrophone,
        SpeechClipTrouble.noProgram => DictationState.noProgram,
        SpeechClipTrouble.other => DictationState.failed,
      };

  static String _words(Object failure) =>
      failure is AnyhowException ? failure.message : '$failure';

  Future<void> _close() async {
    await _recorder?.cancel();
    await _recorder?.dispose();
  }

  @override
  void dispose() {
    _disposed = true;
    _exit.dispose();
    _limit?.cancel();
    draft.text.removeListener(_typed);
    if (_state == DictationState.modelComing) engine.stopDownload();
    unawaited(_download?.cancel());
    // A start under way closes the recorder itself, once it is through.
    if (_state != DictationState.starting) unawaited(_close());
    super.dispose();
  }
}
