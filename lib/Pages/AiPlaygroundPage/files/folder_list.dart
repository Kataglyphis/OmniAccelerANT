import 'dart:async';

import 'package:anthology/Widgets/Scroll/details_tile.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/files/files_words.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/files/folder_dialogs.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_client.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_controller.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_figures.dart';
import 'package:omni_accelerant/src/rust/api/knowledge.dart';

/// Says after a reading how many files it left out, and opens to the reasons; the folders below have them at any time.
class LeftOutTile extends StatelessWidget {
  const LeftOutTile({super.key, required this.reader});

  final KnowledgeController reader;

  static bool tells(KnowledgeController reader) =>
      reader.readDone && reader.sources.leftOut > 0;

  @override
  Widget build(BuildContext context) {
    final Iterable<KnowledgeSource> short = reader.sources.where(
      (KnowledgeSource source) => <KnowledgeSource>[source].leftOut > 0,
    );
    return DetailsTile(
      title: AppLocalizations.of(context)!.filesLeftOut(reader.sources.leftOut),
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      children: <Widget>[
        for (final KnowledgeSource source in short) ...<Widget>[
          if (reader.sources.length > 1)
            Text(source.name, style: Theme.of(context).textTheme.titleSmall),
          _Unread(
            key: ValueKey<int>(source.id),
            reader: reader,
            source: source,
          ),
        ],
      ],
    );
  }
}

/// One of the user's folders: how much of it is read, and what can be done with it.
class FolderEntry extends StatelessWidget {
  const FolderEntry({
    super.key,
    required this.reader,
    required this.source,
    required this.onLook,
  });

  final KnowledgeController reader;
  final KnowledgeSource source;

  /// Called as the folder is looked at again: what comes of it stands elsewhere on the page.
  final VoidCallback onLook;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final TextTheme text = Theme.of(context).textTheme;
    final int read = source.counts
        .where((KnowledgeCount c) => c.state == KnowledgeFileState.read)
        .fold(0, (int sum, KnowledgeCount count) => sum + count.files);
    final int all = source.counts.fold(
      0,
      (int sum, KnowledgeCount count) => sum + count.files,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 4,
        children: <Widget>[
          Row(
            spacing: 8,
            children: <Widget>[
              const ExcludeSemantics(child: Icon(Icons.folder_outlined)),
              Expanded(child: Text(source.name, style: text.titleSmall)),
            ],
          ),
          Text(source.root, style: text.bodySmall),
          Text(l10n.filesReadSoFar(read, all)),
          // The card with its progress can be out of sight.
          if (reader.counts(source.id))
            Text(
              l10n.filesCounting(nameWords(source.name), reader.job!.handled),
              style: text.bodySmall,
            )
          else if (source.lookedAtMs case final double looked)
            Text(
              l10n.filesLookedAt(
                DateFormat.yMMMd(
                  l10n.localeName,
                ).format(DateTime.fromMillisecondsSinceEpoch(looked.round())),
              ),
              style: text.bodySmall,
            ),
          if (reader.shutIn(source.id) case final int shut when shut > 0)
            Text(l10n.filesShut(shut)),
          Wrap(
            spacing: 8,
            children: <Widget>[
              TextButton(
                onPressed: () {
                  unawaited(reader.lookAgain(source.id));
                  onLook();
                },
                child: Text(l10n.filesLookAgain),
              ),
              TextButton(
                onPressed: () => renameFolder(context, reader, source),
                child: Text(l10n.filesRename),
              ),
              TextButton(
                onPressed: () => removeFolder(context, reader, source),
                child: Text(l10n.filesRemove),
              ),
            ],
          ),
          if (source.approved)
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text(l10n.filesUnread, style: text.bodyMedium),
              expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[_Unread(reader: reader, source: source)],
            ),
        ],
      ),
    );
  }
}

/// What is not read, by its reason; asked for when somebody opens it, and again after each change of the counts.
class _Unread extends StatefulWidget {
  const _Unread({super.key, required this.reader, required this.source});

  final KnowledgeController reader;
  final KnowledgeSource source;

  @override
  State<_Unread> createState() => _UnreadState();
}

class _UnreadState extends State<_Unread> {
  late Future<List<KnowledgeUnread>> _unread = _ask();

  Future<List<KnowledgeUnread>> _ask() =>
      widget.reader.client.unread(widget.source.id);

  @override
  void didUpdateWidget(_Unread old) {
    super.didUpdateWidget(old);
    if (!identical(old.source, widget.source)) _unread = _ask();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    return FutureBuilder<List<KnowledgeUnread>>(
      future: _unread,
      builder: (context, loaded) => switch (loaded) {
        AsyncSnapshot(:final List<KnowledgeUnread> data) when data.isEmpty =>
          Text(l10n.filesUnreadNone),
        AsyncSnapshot(:final List<KnowledgeUnread> data) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (final KnowledgeUnreadReason reason
                in KnowledgeUnreadReason.values)
              if (_files(data, reason) case final int files when files > 0)
                _Reason(
                  client: widget.reader.client,
                  id: widget.source.id,
                  reason: reason,
                  files: files,
                ),
          ],
        ),
        AsyncSnapshot(hasError: true) => Text(l10n.filesFailInternal),
        _ => const LinearProgressIndicator(),
      },
    );
  }

  static int _files(
    List<KnowledgeUnread> unread,
    KnowledgeUnreadReason reason,
  ) => unread
      .where((KnowledgeUnread group) => group.reason == reason)
      .fold(0, (int sum, KnowledgeUnread group) => sum + group.files);
}

/// One reason, and on request the first files it is true for.
class _Reason extends StatelessWidget {
  const _Reason({
    required this.client,
    required this.id,
    required this.reason,
    required this.files,
  });

  final KnowledgeClient client;
  final int id;
  final KnowledgeUnreadReason reason;
  final int files;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      childrenPadding: const EdgeInsets.only(bottom: 8),
      expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
      title: Text(unreadWords(reason, l10n)),
      subtitle: Text(l10n.filesCount(files)),
      children: <Widget>[
        _FirstFiles(client: client, id: id, reason: reason, files: files),
      ],
    );
  }
}

class _FirstFiles extends StatefulWidget {
  const _FirstFiles({
    required this.client,
    required this.id,
    required this.reason,
    required this.files,
  });

  /// So many names help to find out which files are meant.
  static const int most = 20;

  final KnowledgeClient client;
  final int id;
  final KnowledgeUnreadReason reason;
  final int files;

  @override
  State<_FirstFiles> createState() => _FirstFilesState();
}

class _FirstFilesState extends State<_FirstFiles> {
  late final Future<List<KnowledgeFile>> _files = widget.client.unreadFiles(
    widget.id,
    widget.reason,
    most: _FirstFiles.most,
  );

  @override
  Widget build(BuildContext context) => FutureBuilder<List<KnowledgeFile>>(
    future: _files,
    builder: (context, loaded) {
      final List<KnowledgeFile> shown = loaded.data ?? const <KnowledgeFile>[];
      final int more = widget.files - shown.length;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 4,
        children: <Widget>[
          if (loaded.hasError)
            Text(AppLocalizations.of(context)!.filesFailInternal)
          else if (!loaded.hasData)
            const LinearProgressIndicator(),
          for (final KnowledgeFile file in shown) Text(nameWords(file.path)),
          if (loaded.hasData && more > 0)
            Text(AppLocalizations.of(context)!.filesUnreadMore(more)),
        ],
      );
    },
  );
}
