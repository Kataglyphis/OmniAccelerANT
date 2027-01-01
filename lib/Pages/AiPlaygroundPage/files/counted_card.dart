import 'package:anthology/Widgets/Scroll/details_tile.dart';
import 'package:anthology/Widgets/Status/status_widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/files/files_words.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_controller.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_figures.dart';
import 'package:omni_accelerant/src/rust/api/knowledge.dart';

/// What a counted folder holds, before any of it is read. The buttons stand above the figures, which fill a low window.
class CountedCard extends StatefulWidget {
  const CountedCard({super.key, required this.reader, required this.source});

  final KnowledgeController reader;
  final KnowledgeSource source;

  @override
  State<CountedCard> createState() => _CountedCardState();
}

class _CountedCardState extends State<CountedCard> {
  late final Set<String> _skip = <String>{...widget.source.skip};

  /// Kept apart from the start: that is what the count found better for them.
  late final Set<String> _apart = <String>{
    ...widget.source.apart,
    ...widget.source.crowded,
  };

  /// The folders right below the source; asked for once somebody chooses among them.
  late final Future<List<KnowledgeFolder>> _folders = _ask();
  List<KnowledgeFolder> _below = const <KnowledgeFolder>[];

  KnowledgeSource get _source => widget.source;

  Future<List<KnowledgeFolder>> _ask() async {
    final List<KnowledgeFolder> below = await widget.reader.client.folders(
      _source.id,
    );
    if (mounted) setState(() => _below = below);
    return below;
  }

  void _toggle(Set<String> chosen, String folder, {required bool on}) =>
      setState(() => on ? chosen.add(folder) : chosen.remove(folder));

  void _read() => widget.reader.approve(
    _source.id,
    skip: _skip.toList(),
    apart: _apart.difference(_skip).toList(),
  );

  Iterable<KnowledgeCount> _in(KnowledgeFileState state) =>
      _source.counts.where((KnowledgeCount count) => count.state == state);

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final List<KnowledgeCount> readable = _in(KnowledgeFileState.waiting)
        .toList();
    final int all = _source.counts.fold(
      0,
      (int sum, KnowledgeCount count) => sum + count.files,
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: <Widget>[
            Text(
              l10n.filesHeld(_source.name, all),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (readable.isNotEmpty)
              ..._room(l10n, readable)
            else if (all > 0)
              Text(l10n.filesNothingReadable),
            _buttons(l10n, readable.isNotEmpty),
            if (readable.isNotEmpty) ...<Widget>[
              DetailsTile(
                title: l10n.filesLeaveOut,
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                children: <Widget>[
                  Text(l10n.filesLeaveOutWhat),
                  _FolderTicks(
                    folders: _folders,
                    skip: _skip,
                    onChanged: (String folder, {required bool read}) =>
                        _toggle(_skip, folder, on: !read),
                  ),
                ],
              ),
              if (_source.crowded.isNotEmpty) _crowded(l10n),
              _Counts(
                title: l10n.filesReadable,
                rows: <Widget>[
                  for (final KnowledgeCount count in readable)
                    _CountRow(
                      icon: fileKindIcon(count.kind),
                      words: fileKindWords(count.kind, l10n),
                      figures: l10n.filesFigures(
                        count.files,
                        sizeWords(count.bytes.toInt(), l10n),
                      ),
                    ),
                ],
              ),
            ],
            ..._unreadable(l10n),
            if (widget.reader.shutIn(_source.id) case final int shut
                when shut > 0)
              Text(l10n.filesShut(shut)),
          ],
        ),
      ),
    );
  }

  /// What stays unread from the start, each kind with its reason.
  List<Widget> _unreadable(AppLocalizations l10n) {
    const Map<KnowledgeFileState, KnowledgeUnreadReason> reasons =
        <KnowledgeFileState, KnowledgeUnreadReason>{
          KnowledgeFileState.later: KnowledgeUnreadReason.later,
          KnowledgeFileState.unsupported: KnowledgeUnreadReason.unsupported,
          KnowledgeFileState.tooLarge: KnowledgeUnreadReason.tooLarge,
          KnowledgeFileState.empty: KnowledgeUnreadReason.empty,
        };
    final List<Widget> rows = <Widget>[
      for (final MapEntry(key: state, value: reason) in reasons.entries)
        if (_in(state).toList() case final List<KnowledgeCount> counts
            when counts.isNotEmpty)
          _CountRow(
            icon: fileKindIcon(counts.first.kind),
            words: unreadWords(reason, l10n),
            figures: l10n.filesCount(
              counts.fold(0, (int sum, KnowledgeCount c) => sum + c.files),
            ),
          ),
    ];
    return <Widget>[
      if (rows.isNotEmpty)
        _Counts(
          title: l10n.filesNotReadable,
          rows: <Widget>[
            ...rows,
            Text(
              l10n.filesByNameStill,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
    ];
  }

  Widget _crowded(AppLocalizations l10n) => _Counts(
    title: l10n.filesCrowded,
    rows: <Widget>[
      Text(l10n.filesCrowdedWhat),
      for (final String folder in _source.crowded) ...<Widget>[
        if (folder.isNotEmpty)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(l10n.filesReadToo(folder)),
            value: !_skip.contains(folder),
            onChanged: (bool? read) => _toggle(_skip, folder, on: !read!),
          ),
        CheckboxListTile(
          contentPadding: EdgeInsets.only(left: folder.isEmpty ? 0 : 24),
          controlAffinity: ListTileControlAffinity.leading,
          title: Text(folder.isEmpty ? l10n.filesApartWhole : l10n.filesApart),
          value: _apart.contains(folder) && !_skip.contains(folder),
          onChanged: _skip.contains(folder)
              ? null
              : (bool? apart) => _toggle(_apart, folder, on: apart!),
        ),
      ],
    ],
  );

  List<Widget> _room(AppLocalizations l10n, List<KnowledgeCount> readable) {
    final int needed = roomNeeded(
      readable,
      meaning: widget.reader.meaningOn,
      leftOut: _below.where(
        (KnowledgeFolder folder) => _skip.contains(folder.path),
      ),
    );
    final int? free = widget.reader.freeBytes;
    final String needs = sizeWords(needed, l10n);
    return <Widget>[
      Text(
        free == null
            ? l10n.filesRoomUnknown(needs)
            : l10n.filesRoom(needs, sizeWords(free, l10n)),
      ),
      if (free != null && free < needed)
        StatusNotice(
          tone: StatusTone.warning,
          lines: <String>[l10n.filesRoomShort],
          icon: Icons.sd_storage_outlined,
        ),
    ];
  }

  Widget _buttons(AppLocalizations l10n, bool readable) => Wrap(
    spacing: 8,
    runSpacing: 8,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: <Widget>[
      if (readable)
        FilledButton(
          key: const ValueKey<String>('filesRead'),
          onPressed: _read,
          child: Text(l10n.filesRead),
        ),
      // Nothing was read yet, so nothing is lost and nobody has to be asked.
      TextButton(
        onPressed: () => widget.reader.remove(_source.id),
        child: Text(readable ? l10n.filesDoNotRead : l10n.filesRemove),
      ),
      if (readable) Text(l10n.filesReadsNothingYet),
    ],
  );
}

class _Counts extends StatelessWidget {
  const _Counts({required this.title, required this.rows});

  final String title;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 6,
    children: <Widget>[
      Text(title, style: Theme.of(context).textTheme.titleSmall),
      ...rows,
    ],
  );
}

class _CountRow extends StatelessWidget {
  const _CountRow({
    required this.icon,
    required this.words,
    required this.figures,
  });

  final IconData icon;
  final String words;
  final String figures;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 8,
    children: <Widget>[
      ExcludeSemantics(child: Icon(icon, size: 20)),
      Expanded(flex: 3, child: Text(words)),
      Expanded(flex: 2, child: Text(figures, textAlign: TextAlign.end)),
    ],
  );
}

/// The folders right below the source, each with a tick that stands for reading it.
class _FolderTicks extends StatelessWidget {
  const _FolderTicks({
    required this.folders,
    required this.skip,
    required this.onChanged,
  });

  /// Room for about six; a list of thousands scrolls in it and is built only where it shows.
  static const double _height = 440;

  final Future<List<KnowledgeFolder>> folders;
  final Set<String> skip;
  final void Function(String folder, {required bool read}) onChanged;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    return FutureBuilder<List<KnowledgeFolder>>(
      future: folders,
      builder: (context, loaded) => switch (loaded) {
        AsyncSnapshot(:final List<KnowledgeFolder> data) => ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: _height),
          child: ListView.builder(
            shrinkWrap: true,
            primary: false,
            itemCount: data.length,
            itemBuilder: (_, int index) => _tick(l10n, data[index]),
          ),
        ),
        AsyncSnapshot(hasError: true) => Text(l10n.filesFailInternal),
        _ => const LinearProgressIndicator(),
      },
    );
  }

  Widget _tick(AppLocalizations l10n, KnowledgeFolder folder) =>
      CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        controlAffinity: ListTileControlAffinity.leading,
        title: Text(folder.path),
        subtitle: Text(
          l10n.filesFigures(
            folder.files,
            sizeWords(folder.bytes.toInt(), l10n),
          ),
        ),
        value: !skip.contains(folder.path),
        onChanged: (bool? read) => onChanged(folder.path, read: read!),
      );
}
