import 'dart:async';

import 'package:anthology/Widgets/Chat/chat_panel.dart';
import 'package:anthology/Widgets/Scroll/details_tile.dart';
import 'package:anthology/Widgets/Status/status_widgets.dart';
import 'package:anthology/Widgets/stage_start.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/action_notice.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/ai_page_frame.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/files/add_folder.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/files/answer_list.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/files/counted_card.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/files/files_words.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/files/folder_list.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/files/job_card.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/files/meaning_section.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/files/scans_section.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/l10n/shared_words.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_chat.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_controller.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_figures.dart';
import 'package:omni_accelerant/src/knowledge/model_switch.dart' show ModelStep;
import 'package:omni_accelerant/src/rust/api/knowledge.dart';
import 'package:omni_accelerant/src/rust/api/text.dart';

/// The user's own files in the assistant: which folders it reads, how far it is, and the questions about them.
class FilesMode {
  FilesMode(this.reader)
    : chat = KnowledgeChat(reader.client, searched: reader.searched) {
    reader.addListener(_forget);
  }

  final KnowledgeController reader;
  final KnowledgeChat chat;

  /// The conversation quotes the files, so it goes with the last folder.
  void _forget() {
    if (reader.sources.isEmpty && chat.answers.isNotEmpty) chat.clear();
  }

  /// The reader goes on; only the conversation ends with its page.
  void dispose() {
    reader.removeListener(_forget);
    chat.dispose();
  }
}

class FilesPanel extends StatefulWidget {
  const FilesPanel({
    super.key,
    required this.files,
    required this.model,
    required this.modelMissing,
    required this.modelsHere,
    this.extras,
  });

  final FilesMode files;

  /// Who answers; the same choice as in the chat.
  final TextSource model;

  /// What fills the gap while nobody can answer yet; null once somebody can.
  final Widget? modelMissing;

  /// The models of this computer, for the time when the chosen one runs on another.
  final Widget? modelsHere;

  final ChatInputExtras? extras;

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
    if (widget.modelMissing != null || !_reader.canAsk) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_chat.check(widget.model));
    });
  }

  /// What becomes of a folder stands at the top, far above the list of them.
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
            ConversationCard(
              child: ChatStart(
                child: StageStart(
                  lines: <String>[l10n.filesOpening],
                  children: const <Widget>[LinearProgressIndicator()],
                ),
              ),
            )
          else if (_reader.sources.isEmpty) ...<Widget>[
            if (JobCard.tells(_reader)) JobCard(reader: _reader),
            ConversationCard(child: ChatStart(child: _start(l10n))),
            // Without a folder the model still comes or takes room, and only here can somebody end that.
            if (_reader.meaningStep == ModelStep.fetching ||
                _reader.meaningModel.isHere)
              MeaningSection(reader: _reader),
            if (_reader.scanModel.step == ModelStep.fetching ||
                _reader.scanModel.isHere)
              ScansSection(reader: _reader),
          ] else ...<Widget>[
            for (final KnowledgeSource source in _reader.sources)
              if (_undecided(source))
                CountedCard(
                  key: ValueKey<int>(source.id),
                  reader: _reader,
                  source: source,
                ),
            if (JobCard.tells(_reader))
              JobCard(reader: _reader)
            else if (LeftOutTile.tells(_reader))
              LeftOutTile(reader: _reader),
            if (_reader.canAsk) ..._conversation(l10n),
            if (ScansSection.tells(_reader)) ScansSection(reader: _reader),
            if (_reader.meaningPossible) MeaningSection(reader: _reader),
            _folders(l10n),
          ],
        ],
      );
    },
  );

  bool _undecided(KnowledgeSource source) =>
      !source.approved &&
      source.lookedAtMs != null &&
      !_reader.counts(source.id);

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
      ActionNotice(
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
      ActionNotice(
        words: l10n.filesStuck,
        tone: StatusTone.warning,
        icon: Icons.hourglass_bottom,
      ),
    for (final KnowledgeSource source in _reader.sources)
      if (_reader.away.contains(source.id))
        ActionNotice(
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
      else if (_reader.unchanged == source.id)
        ActionNotice(
          words: l10n.filesNothingNew(nameWords(source.name)),
          tone: StatusTone.neutral,
          icon: Icons.check,
        )
      else if (source.doubt case final KnowledgeDoubt doubt
          when !_reader.counts(source.id) && _tells(source, doubt))
        _doubt(l10n, source, doubt),
  ];

  /// A folder that never held anything is no riddle; its own card says that it is empty.
  static bool _tells(KnowledgeSource source, KnowledgeDoubt doubt) =>
      doubt.kind != KnowledgeDoubtKind.nothingFound || source.counts.isNotEmpty;

  Widget _doubt(
    AppLocalizations l10n,
    KnowledgeSource source,
    KnowledgeDoubt doubt,
  ) => ActionNotice(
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
    final bool elsewhere = widget.modelMissing == null && _chat.elsewhere;
    final bool asked = _chat.answers.isNotEmpty;
    final Widget? models = elsewhere ? widget.modelsHere : widget.modelMissing;
    final Widget? missing = elsewhere || models != null
        ? StageStart(
            lines: <String>[
              if (elsewhere)
                l10n.filesModelElsewhere
              else if (!asked)
                l10n.filesModelNext,
            ],
            children: <Widget>[
              ?models,
              if (!asked) StageStartNote(l10n.filesCountsAlone),
            ],
          )
        : null;
    return <Widget>[
      ConversationCard(
        // Cards come and go around it in one frame; the field must not start anew for that.
        key: const ValueKey<String>('conversation'),
        child: ChatFrame(
          onSend: (String question) {
            _chat.ask(
              question,
              widget.modelMissing == null ? widget.model : null,
              early: _reader.sources.toRead > 0,
            );
            _reader.forgetUnchanged();
          },
          onStop: _chat.stop,
          busy: _chat.busy,
          extras: widget.extras,
          child: asked
              ? AnswerList(
                  chat: _chat,
                  reading: _reader.sources.toRead > 0,
                  modelMissing: missing != null,
                )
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
      // Below, so that the first question moves nothing: what the app counts needs none of it.
      if (asked && missing != null)
        Card(
          child: Padding(padding: const EdgeInsets.all(16), child: missing),
        ),
    ];
  }

  Widget _folders(AppLocalizations l10n) => DetailsTile(
    title: l10n.filesFolders,
    childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
    children: <Widget>[
      for (final KnowledgeSource source in _reader.sources) ...<Widget>[
        FolderEntry(
          key: ValueKey<int>(source.id),
          reader: _reader,
          source: source,
          onLook: _showTop,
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
