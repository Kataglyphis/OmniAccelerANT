import 'dart:async';

import 'package:anthology/Widgets/Status/status_widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/action_notice.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/native_model_panel.dart'
    show describeModelFailure;
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/l10n/shared_words.dart';
import 'package:omni_accelerant/src/speech/dictation.dart';

/// The microphone beside the text field. It stays pressable all the time: a button that goes dead loses the focus, and
/// a keyboard or a screen reader needs it for the second press.
class DictationButton extends StatefulWidget {
  const DictationButton({super.key, required this.dictation});

  final Dictation dictation;

  @override
  State<DictationButton> createState() => _DictationButtonState();
}

class _DictationButtonState extends State<DictationButton> {
  Dictation get _dictation => widget.dictation;

  @override
  void initState() {
    super.initState();
    _dictation.buttons += 1;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!TickerMode.valuesOf(context).enabled) _finish();
  }

  @override
  void dispose() {
    _dictation.buttons -= 1;
    // Another mode's text field has a button of its own by now, unless it shows no field.
    if (_dictation.buttons == 0) _finish();
    super.dispose();
  }

  /// Nothing listens where nobody sees it. After this frame: it tells the page that is being built.
  void _finish() {
    final Dictation dictation = _dictation;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => unawaited(dictation.finish()),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _dictation,
    builder: (context, _) {
      final AppLocalizations l10n = AppLocalizations.of(context)!;
      final ColorScheme colors = Theme.of(context).colorScheme;
      final bool listening = _dictation.state == DictationState.listening;
      const Widget waiting = SizedBox.square(
        dimension: 20,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
      final (String says, Widget icon) = switch (_dictation.state) {
        DictationState.listening => (
          l10n.dictationStop,
          const Icon(Icons.stop),
        ),
        DictationState.writing => (l10n.dictationWriting, waiting),
        DictationState.modelComing => (l10n.aiModelComing, waiting),
        _ => (l10n.dictationSpeak, const Icon(Icons.mic_none)),
      };
      return IconButton(
        key: const ValueKey<String>('dictation'),
        tooltip: says,
        style: listening
            ? IconButton.styleFrom(
                backgroundColor: colors.errorContainer,
                foregroundColor: colors.onErrorContainer,
              )
            : null,
        icon: icon,
        onPressed: _dictation.press,
      );
    },
  );
}

/// What the microphone does or lacks, in one sentence above the text field, with the way on.
class DictationNote extends StatelessWidget {
  const DictationNote({super.key, required this.dictation});

  final Dictation dictation;

  static int _megabytes(int bytes) => (bytes / 1000000).round();

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    return switch (dictation.state) {
      DictationState.idle || DictationState.starting => const SizedBox.shrink(),
      DictationState.modelComing => _progress(l10n),
      DictationState.listening => _says(l10n.dictationListening, Icons.mic),
      DictationState.writing => _says(l10n.dictationWriting, Icons.edit_note),
      DictationState.modelReady => _says(
        l10n.dictationReady,
        Icons.check,
        tone: StatusTone.success,
      ),
      DictationState.modelMissing => _says(
        l10n.dictationModel(_megabytes(dictation.engine.bytes)),
        Icons.download,
        actions: _offer(l10n),
      ),
      DictationState.modelFailed => ActionNotice(
        words: switch (dictation.downloadFailure) {
          null => l10n.aiModelFailedNetwork,
          final kind => describeModelFailure(kind, l10n),
        },
        tone: StatusTone.error,
        icon: Icons.error_outline,
        detail: dictation.detail,
        actions: _offer(l10n),
      ),
      DictationState.failed => ActionNotice(
        words: l10n.dictationFailed,
        tone: StatusTone.error,
        icon: Icons.error_outline,
        detail: dictation.detail,
      ),
      DictationState.nothingHeard => _wrong(l10n.dictationNothing),
      DictationState.noMicrophone => _wrong(l10n.dictationNoMicrophone),
      DictationState.notAllowed => _wrong(l10n.dictationNotAllowed),
      DictationState.noProgram => _wrong(l10n.dictationNoProgram),
    };
  }

  Widget _says(
    String words,
    IconData icon, {
    StatusTone tone = StatusTone.neutral,
    List<Widget> actions = const <Widget>[],
  }) => ActionNotice(
    words: words,
    tone: tone,
    icon: icon,
    live: true,
    actions: actions,
  );

  Widget _wrong(String words) =>
      _says(words, Icons.mic_off_outlined, tone: StatusTone.warning);

  List<Widget> _offer(AppLocalizations l10n) => <Widget>[
    FilledButton.icon(
      onPressed: dictation.fetchModel,
      icon: const Icon(Icons.download),
      label: Text(l10n.shared.aiModelDownload),
    ),
    TextButton(onPressed: dictation.dismiss, child: Text(l10n.dictationNotNow)),
  ];

  Widget _progress(AppLocalizations l10n) {
    final int all = dictation.engine.bytes;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: <Widget>[
        LinearProgressIndicator(value: dictation.fetched / all),
        Text(
          l10n.shared.aiModelDownloading(
            _megabytes(dictation.fetched),
            '${_megabytes(all)}',
          ),
        ),
        TextButton(
          onPressed: dictation.stopFetching,
          child: Text(l10n.shared.aiModelCancel),
        ),
      ],
    );
  }
}
