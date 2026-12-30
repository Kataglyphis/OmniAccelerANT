import 'dart:async';

import 'package:anthology/Widgets/Chat/chat_panel.dart';
import 'package:anthology/Widgets/Scroll/details_tile.dart';
import 'package:anthology/Widgets/Status/status_widgets.dart';
import 'package:anthology/Widgets/stage_start.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_page_frame.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/files/add_folder.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/files/answer_list.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/files/counted_card.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/files/files_words.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/files/folder_list.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/files/job_card.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/l10n/shared_words.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_chat.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_controller.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_figures.dart';
import 'package:omni_accelerant/src/rust/api/knowledge.dart';
import 'package:omni_accelerant/src/rust/api/text.dart';

/// The user's own files in the assistant: which folders it reads, how far it is, and the questions about them.
class FilesMode {
  FilesMode(this.reader) : chat = KnowledgeChat(reader.client);

  final KnowledgeController reader;
  final KnowledgeChat chat;

  /// The reader goes on; only the conversation ends with its page.
  void dispose() => chat.dispose();
}

class FilesPanel extends StatefulWidget {
  const FilesPanel({
    super.key,
    required this.files,
    required this.model,
    required this.closed,
    required this.modelMissing,
    required this.modelsHere,
  });

  final FilesMode files;

  /// Who answers; the same choice as in the chat.
  final TextSource model;

  /// Why nobody can answer yet, and what fills that gap.
  final String? closed;
  final Widget? modelMissing;

  /// The models of this computer, for the time when the chosen one runs on another.
  final Widget? modelsHere;

  @override
  State<FilesPanel> createState() => _FilesPanelState();
}

class _FilesPanelState extends State<FilesPanel> {
  KnowledgeController get _reader => widget.files.reader;
  KnowledgeChat get _chat => widget.files.chat;

  @override
  void initState() {
    super.initState();
    // After this frame: it tells the page that is being built.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => unawaited(_reader.show()),
    );
  }

  /// Asks about the chosen model once a question is possible. The core refuses one elsewhere anyhow; known now, the page
  /// says it before somebody types.
  void _check() {
    if (widget.closed != null || !_reader.canAsk) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_chat.check(widget.model));
    });
  }

  /// The count of a further folder stands at the top, far above the list it was added in.
  void _showTop() => unawaited(
    Scrollable.ensureVisible(
      context,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 260),
    ),
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge(<Listenable>[_reader, _chat]),
    builder: (context, _) {
      final AppLocalizations l10n = AppLocalizations.of(context)!;
      _check();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: <Widget>[
          ..._notices(l10n),
          if (!_reader.known)
            const ConversationCard(child: SizedBox.shrink())
          else if (_reader.sources.isEmpty)
            ConversationCard(child: ChatStart(child: _start(l10n)))
          else ...<Widget>[
            for (final KnowledgeSource source in _reader.sources)
              if (_undecided(source))
                CountedCard(
                  key: ValueKey<int>(source.id),
                  reader: _reader,
                  source: source,
                ),
            if (JobCard.tells(_reader)) JobCard(reader: _reader),
            if (_reader.canAsk) ..._conversation(l10n),
            if (_reader.offer != null || _reader.meaningOn) _meaning(l10n),
            _folders(l10n),
          ],
        ],
      );
    },
  );

  bool _undecided(KnowledgeSource source) =>
      !source.approved && source.lookedAtMs != null && !_isLookedAt(source);

  bool _isLookedAt(KnowledgeSource source) =>
      _reader.working &&
      _reader.job?.job == KnowledgeJobKind.look &&
      _reader.job?.source == source.id;

  Widget _start(AppLocalizations l10n) => StageStart(
    icon: Icons.folder_open,
    title: l10n.filesStartTitle,
    lines: <String>[l10n.filesStartWhat],
    children: <Widget>[
      AddFolder(reader: _reader),
      StageStartNote(l10n.filesCountsFirst),
    ],
  );

  List<Widget> _notices(AppLocalizations l10n) => <Widget>[
    if (_reader.failure case final KnowledgeFailure failure)
      _Notice(
        words: describeKnowledgeFailure(
          failure,
          l10n,
          sources: _reader.sources,
        ),
        tone: StatusTone.error,
        icon: Icons.error_outline,
        actions: <Widget>[
          if (!_reader.working)
            TextButton(
              onPressed: _reader.goOn,
              child: Text(l10n.filesTryAgain),
            ),
        ],
      ),
    if (_reader.job?.state == KnowledgeJobState.stuck)
      _Notice(
        words: l10n.filesStuck,
        tone: StatusTone.warning,
        icon: Icons.hourglass_bottom,
      ),
    for (final KnowledgeSource source in _reader.sources)
      if (_reader.away.contains(source.id))
        _Notice(
          words: _reader.waitsFor(source.id)
              ? l10n.filesAway(source.name)
              : l10n.filesAwayIdle(source.name),
          tone: StatusTone.neutral,
          icon: Icons.cloud_off_outlined,
          actions: <Widget>[
            if (!_reader.waitsFor(source.id))
              TextButton(
                onPressed: () => _reader.lookAgain(source.id),
                child: Text(l10n.filesTryAgain),
              ),
          ],
        )
      else if (source.doubt case final KnowledgeDoubt doubt
          when !_isLookedAt(source) && _tells(source, doubt))
        _doubt(l10n, source, doubt),
  ];

  /// A folder that never held anything is no riddle; its own card says that it is empty.
  static bool _tells(KnowledgeSource source, KnowledgeDoubt doubt) =>
      doubt.kind != KnowledgeDoubtKind.nothingFound || source.counts.isNotEmpty;

  Widget _doubt(
    AppLocalizations l10n,
    KnowledgeSource source,
    KnowledgeDoubt doubt,
  ) => _Notice(
    words: switch (doubt.kind) {
      KnowledgeDoubtKind.nothingFound => l10n.filesEmptyNow(source.name),
      KnowledgeDoubtKind.manyMissing => l10n.filesManyGone(
        source.name,
        doubt.missing,
        doubt.known,
      ),
      KnowledgeDoubtKind.stopped => l10n.filesCountCut(source.name),
    },
    tone: StatusTone.warning,
    icon: Icons.help_outline,
    actions: <Widget>[
      TextButton(
        onPressed: () => _reader.lookAgain(source.id),
        child: Text(l10n.filesCountAgain),
      ),
      if (doubt.kind != KnowledgeDoubtKind.stopped)
        TextButton(
          onPressed: () => _reader.lookAgain(source.id, acceptMissing: true),
          child: Text(l10n.filesReallyGone),
        ),
    ],
  );

  List<Widget> _conversation(AppLocalizations l10n) {
    final bool elsewhere = widget.closed == null && _chat.elsewhere;
    final bool asked = _chat.answers.isNotEmpty;
    final Widget? models = elsewhere ? widget.modelsHere : widget.modelMissing;
    final Widget? missing = elsewhere || models != null
        ? StageStart(
            lines: <String>[
              elsewhere ? l10n.filesModelElsewhere : l10n.filesModelNext,
            ],
            children: <Widget>[?models],
          )
        : null;
    return <Widget>[
      if (asked && missing != null)
        Card(
          child: Padding(padding: const EdgeInsets.all(16), child: missing),
        ),
      ConversationCard(
        child: ChatFrame(
          onSend: (String question) => _chat.ask(question, widget.model),
          onStop: _chat.stop,
          busy: _chat.busy,
          closed: elsewhere ? l10n.filesModelFirst : widget.closed,
          child: asked
              ? AnswerList(chat: _chat, reading: _reader.sources.toRead > 0)
              : ChatStart(
                  child:
                      missing ??
                      StageStart(
                        title: l10n.filesAsk,
                        lines: <String>[l10n.filesAskExample],
                      ),
                ),
        ),
      ),
      if (asked)
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: _chat.clear,
            icon: const Icon(Icons.restart_alt),
            label: Text(l10n.shared.aiClear),
          ),
        ),
    ];
  }

  Widget _meaning(AppLocalizations l10n) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8,
    children: <Widget>[
      _MeaningSwitch(reader: _reader),
      if (_reader.meaningFailure case final KnowledgeFailure failure)
        _Notice(
          // Whatever its server said, the person can only start it again.
          words: failure.kind == KnowledgeFailureKind.model
              ? l10n.filesFailMeaning
              : describeKnowledgeFailure(failure, l10n),
          tone: StatusTone.warning,
          icon: Icons.help_outline,
          actions: <Widget>[
            TextButton(
              onPressed: _reader.goOn,
              child: Text(l10n.filesTryAgain),
            ),
          ],
        ),
    ],
  );

  Widget _folders(AppLocalizations l10n) => DetailsTile(
    title: l10n.filesFolders,
    childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
    children: <Widget>[
      for (final KnowledgeSource source in _reader.sources) ...<Widget>[
        FolderEntry(
          key: ValueKey<int>(source.id),
          reader: _reader,
          source: source,
        ),
        const Divider(),
      ],
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(
          l10n.filesAddAnother,
          style: Theme.of(context).textTheme.titleSmall,
        ),
      ),
      AddFolder(reader: _reader, onTaken: _showTop),
    ],
  );
}

/// The one switch of the search by meaning; it waits while the index is opened anew.
class _MeaningSwitch extends StatefulWidget {
  const _MeaningSwitch({required this.reader});

  final KnowledgeController reader;

  @override
  State<_MeaningSwitch> createState() => _MeaningSwitchState();
}

class _MeaningSwitchState extends State<_MeaningSwitch> {
  bool _turning = false;

  Future<void> _turn(bool on) async {
    setState(() => _turning = true);
    await widget.reader.setMeaning(on: on);
    if (mounted) setState(() => _turning = false);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    return SwitchListTile(
      key: const ValueKey<String>('filesMeaning'),
      title: Text(l10n.filesMeaning),
      subtitle: Text(l10n.filesMeaningWhat),
      value: widget.reader.meaningOn,
      onChanged: _turning ? null : _turn,
    );
  }
}

/// A boxed status with what can be done about it.
class _Notice extends StatelessWidget {
  const _Notice({
    required this.words,
    required this.tone,
    required this.icon,
    this.actions = const <Widget>[],
  });

  final String words;
  final StatusTone tone;
  final IconData icon;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      SizedBox(
        width: double.infinity,
        child: StatusNotice(tone: tone, lines: <String>[words], icon: icon),
      ),
      if (actions.isNotEmpty) Wrap(spacing: 8, children: actions),
    ],
  );
}
