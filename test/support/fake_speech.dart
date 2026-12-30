import 'dart:async';

import 'package:anthology/Widgets/Chat/chat_input.dart' show ChatDraft;
import 'package:omni_accelerant/src/rust/api/text_models.dart';
import 'package:omni_accelerant/src/speech/dictation.dart';
import 'package:omni_accelerant/src/speech/speech_clip.dart';
import 'package:omni_accelerant/src/speech/speech_engine.dart';

/// A microphone and a speech model in one, both led by a test; [log] has what they were asked for, in order.
class FakeSpeech implements SpeechClipRecorder, SpeechEngine {
  FakeSpeech({this.installed = true});

  final List<String> log = <String>[];

  @override
  bool installed;
  bool allowed = true;

  /// Why the next start fails.
  SpeechClipFailure? refusal;

  /// Holds the starts back.
  Completer<void>? startWaits;

  /// The file of a clip; null where none was written.
  String? clip = '/clips/speech-1.wav';

  /// What a clip says; a [failure] comes instead of it, and both wait for [writeWaits].
  String words = 'Wann endet mein Vertrag?';
  Object? failure;
  Completer<void>? writeWaits;

  /// The microphone goes away.
  late void Function(SpeechClipFailure failure) lose;
  StreamController<TextModelEvent>? coming;

  Dictation over(ChatDraft draft) =>
      Dictation(draft: draft, engine: this, newRecorder: () => this);

  void progress(int bytes) => coming!.add(
    TextModelEvent(
      kind: TextModelEventKind.progress,
      bytes: BigInt.from(bytes),
      total: BigInt.from(this.bytes),
    ),
  );

  void done() {
    installed = true;
    coming!.add(
      TextModelEvent(
        kind: TextModelEventKind.done,
        bytes: BigInt.from(bytes),
        modelDir: '/models/speech',
      ),
    );
  }

  void downloadFails(TextModelFailureKind kind) => coming!.add(
    TextModelEvent(
      kind: TextModelEventKind.failed,
      bytes: BigInt.zero,
      failure: TextModelFailure(kind: kind, message: 'why: ${kind.name}'),
    ),
  );

  @override
  int get bytes => 292886385;

  @override
  Stream<TextModelEvent> download() {
    log.add('download');
    return (coming = StreamController<TextModelEvent>()).stream;
  }

  /// As the core does it: a stopped download ends as a failed one.
  @override
  void stopDownload() {
    log.add('stop the download');
    downloadFails(TextModelFailureKind.cancelled);
  }

  @override
  Future<String> transcribe(String path) async {
    log.add('write $path');
    await writeWaits?.future;
    if (failure case final Object failure) throw failure;
    return words;
  }

  @override
  void whenLost(void Function(SpeechClipFailure failure) lost) => lose = lost;

  @override
  Future<bool> hasPermission() async => allowed;

  @override
  Future<void> start() async {
    log.add('start');
    await startWaits?.future;
    if (refusal case final SpeechClipFailure refusal) throw refusal;
  }

  @override
  Future<String?> stop() async {
    log.add('stop');
    return clip;
  }

  @override
  Future<void> cancel() async => log.add('cancel');

  @override
  Future<void> dispose() async => log.add('dispose');
}
