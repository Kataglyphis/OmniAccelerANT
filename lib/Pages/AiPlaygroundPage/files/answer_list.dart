import 'package:anthology/Widgets/Chat/chat_message_list.dart';
import 'package:anthology/Widgets/Chat/chat_entry.dart';
import 'package:anthology/Widgets/Status/status_widgets.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/rendering.dart' show RenderAbstractViewport;
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/files/files_words.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/files/source_tile.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/l10n/shared_words.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_chat.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_client.dart';
import 'package:omni_accelerant/src/rust/api/knowledge.dart';

const String _sourceLink = '#source-';

final RegExp _numbers = RegExp(r'\[(\d+(?:\s*,\s*\d+)*)\](?!\()');

final RegExp _marks = RegExp(r'[!-/:-@\[-`{-~]');
final RegExp _lineEnds = RegExp(r'[\r\n]');

/// A name without one, such as `[1]`, would take the numbers of the sources along.
final RegExp _letter = RegExp(r'\p{L}', unicode: true);

/// [text] with the names of [files] as they are: Markdown would take the `1.` or the `_` of a name for its own.
String keepNames(String text, Iterable<KnowledgeFile> files) {
  final List<String> names =
      <String>{
          for (final KnowledgeFile file in files) ...<String>[
            file.path.replaceAll(_lineEnds, ' '),
            nameOf(file.path).replaceAll(_lineEnds, ' '),
          ],
        }.where(_letter.hasMatch).toList()
        // A path before the name it ends with.
        ..sort((String a, String b) => b.length - a.length);
  if (names.isEmpty) return text;
  // The core writes `[2]` in a name as `(2)`. In a model's code marks nothing has to be escaped.
  final String any = names
      .map(RegExp.escape)
      .join('|')
      .replaceAll(r'\[', r'[\[(]')
      .replaceAll(r'\]', r'[\])]');
  return text.replaceAllMapped(
    RegExp('(?<!`)(?:$any)'),
    (Match name) =>
        nameWords(name[0]!)
            .replaceAllMapped(_marks, (Match mark) => '\\${mark[0]}'),
  );
}

/// [text] with each number of one of its [places] as a link to it; any other bracket stays as it is.
String linkSources(String text, int places) =>
    text.replaceAllMapped(_numbers, (Match match) {
      // A figure can be too long for a number.
      final List<int?> numbers = <int?>[
        for (final String number in match[1]!.split(',')) int.tryParse(number),
      ];
      return numbers.every(
            (int? number) => number != null && number >= 1 && number <= places,
          )
          ? numbers
                .map((int? number) => '[\\[$number\\]]($_sourceLink$number)')
                .join(' ')
          : match[0]!;
    });

/// The questions about the files and their answers. The newest question stays in view while its answer grows, for the
/// answer is read from its beginning.
class AnswerList extends StatefulWidget {
  const AnswerList({
    super.key,
    required this.chat,
    required this.reading,
    required this.modelMissing,
  });

  final KnowledgeChat chat;

  /// Files still wait to be read, so an answer may come later.
  final bool reading;

  /// The page asks for a model below the conversation.
  final bool modelMissing;

  @override
  State<AnswerList> createState() => _AnswerListState();
}

class _AnswerListState extends State<AnswerList> {
  final ScrollController _scroll = ScrollController();
  final GlobalKey _newest = GlobalKey();

  /// What stands under the words of the newest answer.
  final GlobalKey _under = GlobalKey();

  /// The tile of the source a number led to.
  GlobalKey<SourceTileState>? _marked;
  bool _follows = true;

  /// The page itself moves the list just now, not the reader.
  bool _moving = false;
  int _seen = 0;

  /// The tile of each place: a later list may have the place elsewhere, and what the reader opened in it moves along.
  final Map<(int, int, int, int), GlobalKey<SourceTileState>> _tiles =
      <(int, int, int, int), GlobalKey<SourceTileState>>{};

  /// The tiles of the newest answer as they stand there while it grows, and the one the reader opened last.
  List<GlobalKey> _shown = const <GlobalKey>[];
  GlobalKey<SourceTileState>? _opened;

  /// The newest answer is still written, as it stands there now.
  bool _grows = false;

  @override
  void didUpdateWidget(AnswerList old) {
    super.didUpdateWidget(old);
    final int asked = widget.chat.answers.length;
    if (asked != _seen) {
      _seen = asked;
      _follows = true;
      _marked = null;
      _shown = const <GlobalKey>[];
      _opened = null;
    }
    final (GlobalKey, double)? held = _follows ? null : _inView();
    final bool goes = held == null && _wordsGo();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _showNewest();
      _hold(held);
      if (goes) _showDoubt();
    });
  }

  List<GlobalKey<SourceTileState>> _tilesOf(int answer) {
    final Map<(int, int), int> seen = <(int, int), int>{};
    return <GlobalKey<SourceTileState>>[
      for (final KnowledgePlace place
          in widget.chat.answers[answer].found?.places ??
              const <KnowledgePlace>[])
        _tiles.putIfAbsent((
          answer,
          place.file.id,
          place.passage,
          seen.update(
            (place.file.id, place.passage),
            (int before) => before + 1,
            ifAbsent: () => 0,
          ),
        ), GlobalKey<SourceTileState>.new),
    ];
  }

  /// Where [part] begins and ends in the whole list; all of what stands under the key without one.
  (double, double)? _span(GlobalKey key, [(RenderBox, Rect)? part]) {
    final RenderObject? box =
        part?.$1 ?? key.currentContext?.findRenderObject();
    if (box is! RenderBox) return null;
    final Rect rect = part?.$2 ?? Offset.zero & box.size;
    final double top = RenderAbstractViewport.of(box)
        .getOffsetToReveal(box, 0, rect: rect)
        .offset;
    return (top, top + rect.height);
  }

  /// The tile that the reader looks at and where it stands, if the tiles are about to be others or to get their marks.
  (GlobalKey, double)? _inView() {
    final int newest = widget.chat.answers.length - 1;
    if (newest < 0 || !_scroll.hasClients) return null;
    final List<GlobalKey> next = _tilesOf(newest);
    final bool ends = _grows && !widget.chat.answers[newest].running;
    if (!ends && listEquals(next, _shown)) return null;
    final double from = _scroll.offset;
    final double to = from + _scroll.position.viewportDimension;
    // Whoever reads the last words of the answer stays with them.
    final bool reads = ends && from < (_span(_under)?.$1 ?? 0);
    for (final GlobalKey tile in <GlobalKey>[?_opened, if (!reads) ..._shown]) {
      if (!next.contains(tile)) continue;
      if (_span(tile) case (final double top, final double bottom)
          when bottom > from && top < to) {
        return (tile, top);
      }
    }
    return null;
  }

  /// The reader is in the words of the newest answer, and a doubt takes their place now.
  bool _wordsGo() {
    final FileAnswer? newest = widget.chat.answers.lastOrNull;
    if (!_grows || newest?.unsure == null || !_scroll.hasClients) return false;
    return _scroll.offset < (_span(_under)?.$1 ?? 0);
  }

  /// Goes back to the begin of the newest answer, if that is out of view.
  void _showDoubt() {
    if (!mounted || !_scroll.hasClients) return;
    if (_span(_newest) case (_, final double end) when end < _scroll.offset) {
      _follows = true;
      _showNewest();
      _follows = false;
    }
  }

  /// Moves the list along with the tile the reader looks at.
  void _hold((GlobalKey, double)? held) {
    if (held == null || !mounted || !_scroll.hasClients) return;
    final (GlobalKey tile, double before) = held;
    final (double, double)? now = _span(tile);
    if (now == null || now.$1 == before) return;
    final ScrollPosition list = _scroll.position;
    _moving = true;
    list.jumpTo(
      (list.pixels + now.$1 - before).clamp(
        list.minScrollExtent,
        list.maxScrollExtent,
      ),
    );
    _moving = false;
  }

  void _showNewest() {
    final RenderObject? newest = _newest.currentContext?.findRenderObject();
    if (!mounted || !_follows || newest == null || !_scroll.hasClients) return;
    _moving = true;
    _scroll.position.ensureVisible(newest);
    _moving = false;
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _followLink(int answer, String link) {
    // A model's own link, or one out of a file, leads nowhere: it could carry the question away.
    if (!link.startsWith(_sourceLink)) return;
    final int? number = int.tryParse(link.substring(_sourceLink.length));
    final List<GlobalKey<SourceTileState>> tiles = _tilesOf(answer);
    if (number == null || number < 1 || number > tiles.length) return;
    final GlobalKey<SourceTileState> tile = tiles[number - 1];
    _follows = false;
    setState(() => _marked = tile);
    // The tile opens in this frame, and a second tap on the number leads back to it.
    WidgetsBinding.instance.addPostFrameCallback((_) => _showTile(tile));
  }

  void _showTile(GlobalKey<SourceTileState> tile) {
    final RenderObject? box = tile.currentContext?.findRenderObject();
    if (!mounted || box == null || !_scroll.hasClients) return;
    _moving = true;
    _scroll.position.ensureVisible(box, alignment: 0.5);
    _moving = false;
    _showMark(tile);
  }

  /// Moves the list to the marked line of [tile], unless that is in view: an opened text can be taller than the list.
  void _showMark(GlobalKey<SourceTileState> tile) {
    final (RenderBox, Rect)? mark = tile.currentState?.markInView;
    if (!mounted || mark == null || !_scroll.hasClients) return;
    final (double top, double bottom) = _span(tile, mark)!;
    final ScrollPosition list = _scroll.position;
    final double room = list.viewportDimension;
    if (top >= list.pixels && bottom <= list.pixels + room) return;
    _moving = true;
    list.jumpTo(
      ((top + bottom - room) / 2).clamp(
        list.minScrollExtent,
        list.maxScrollExtent,
      ),
    );
    _moving = false;
  }

  @override
  Widget build(BuildContext context) {
    final List<FileAnswer> answers = widget.chat.answers;
    _seen = answers.length;
    return NotificationListener<ScrollStartNotification>(
      onNotification: (ScrollStartNotification scroll) {
        // The keys and the scroll bar move it without the notification of a user's scroll.
        if (scroll.depth == 0 && !_moving) _follows = false;
        return false;
      },
      child: SingleChildScrollView(
        controller: _scroll,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: <Widget>[
            for (final (int index, FileAnswer answer)
                in answers.indexed) ...<Widget>[
              KeyedSubtree(
                key: index == answers.length - 1 ? _newest : null,
                child: ChatBubble(
                  entry: ChatEntry(role: ChatRole.user, text: answer.question),
                ),
              ),
              _bubble(index, answer),
            ],
          ],
        ),
      ),
    );
  }

  Widget _bubble(int index, FileAnswer answer) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final KnowledgeFound? found = answer.found;
    final List<GlobalKey<SourceTileState>> tiles = _tilesOf(index);
    final bool isNewest = index == widget.chat.answers.length - 1;
    if (isNewest) {
      _shown = tiles;
      _grows = answer.running;
    }
    return ChatBubble(
      entry: ChatEntry(
        role: ChatRole.assistant,
        text: answer.nothing
            ? <String>[
                l10n.filesNothing,
                if (widget.reading)
                  l10n.filesStillReading
                else if (answer.early)
                  l10n.filesReadSince,
              ].join(' ')
            : linkSources(
                keepNames(answer.text, <KnowledgeFile>[
                  ...?found?.places.map((KnowledgePlace place) => place.file),
                  ...?found?.unread,
                  ...?found?.withheld,
                ]),
                tiles.length,
              ),
        streaming: answer.running,
      ),
      onLink: (String link) => _followLink(index, link),
      footer: _Footer(
        key: isNewest ? _under : null,
        answer: answer,
        client: widget.chat.client,
        modelMissing: widget.modelMissing,
        marked: _marked,
        tiles: tiles,
        onOpened: (GlobalKey<SourceTileState> tile) {
          _opened = tile;
          _follows = false;
          WidgetsBinding.instance.addPostFrameCallback((_) => _showMark(tile));
        },
      ),
    );
  }
}

/// Under an answer: how far it is, what was done for it, what to keep in mind about it, and what it is from.
class _Footer extends StatelessWidget {
  const _Footer({
    super.key,
    required this.answer,
    required this.client,
    required this.modelMissing,
    required this.marked,
    required this.tiles,
    required this.onOpened,
  });

  /// So many files are named that nobody read; the folder's own list has the rest.
  static const int _unreadNamed = 10;

  final FileAnswer answer;
  final KnowledgeClient client;
  final bool modelMissing;
  final GlobalKey? marked;

  /// One for each place that was found.
  final List<GlobalKey<SourceTileState>> tiles;
  final ValueChanged<GlobalKey<SourceTileState>> onOpened;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final ThemeData theme = Theme.of(context);
    final TextTheme text = theme.textTheme;
    final KnowledgeFound? found = answer.found;
    final KnowledgeFailure? failure = answer.needsModel ? null : answer.failure;
    final List<KnowledgeFile> named = answer.named;
    final String steps = stepsWords(
      found?.steps ?? const <KnowledgeStep>[],
      l10n,
    );
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: <Widget>[
          if (failure != null)
            StatusNotice.error(
              describeKnowledgeFailure(failure, l10n),
              icon: Icons.error_outline,
            ),
          if (_doubt(l10n) case final String doubt)
            // The words of the model are gone from the screen, which only an eye would notice.
            Semantics(
              container: true,
              liveRegion: true,
              child: Text(doubt, style: text.bodySmall),
            ),
          for (final String line in _lines(l10n))
            Text(line, style: text.bodySmall),
          if (found != null) ...<Widget>[
            if (steps.isNotEmpty)
              Text(
                steps,
                style: text.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ..._places(found.places, l10n, text),
            if (named.isNotEmpty)
              Text(l10n.filesNameFits, style: text.titleSmall),
            for (final KnowledgeFile file in named)
              NamedFile(file: file, client: client),
            ..._unread(l10n, text),
          ],
        ],
      ),
    );
  }

  /// What was found; if the answer is not certain, first where a person looks best.
  List<Widget> _places(
    List<KnowledgePlace> places,
    AppLocalizations l10n,
    TextTheme text,
  ) {
    final int best = answer.best.length;
    return <Widget>[
      for (final (int at, int index) in answer.order.indexed) ...<Widget>[
        if (at == 0 && best > 0)
          Text(l10n.filesBest, style: text.titleSmall)
        else if (at == best)
          Text(
            best > 0 ? l10n.filesOthers : l10n.filesSources,
            style: text.titleSmall,
          ),
        SourceTile(
          key: tiles[index],
          number: index + 1,
          place: places[index],
          client: client,
          evidence: answer.evidenceAt(index),
          marked: marked == tiles[index],
          onOpened: () => onOpened(tiles[index]),
        ),
      ],
    ];
  }

  /// The files nobody read under their reasons, as the folder's own list has them.
  List<Widget> _unread(AppLocalizations l10n, TextTheme text) {
    final List<KnowledgeFile> unsaid = answer.unsaid;
    if (unsaid.isEmpty) return const <Widget>[];
    final Map<String, List<KnowledgeFile>> reasons =
        <String, List<KnowledgeFile>>{};
    for (final KnowledgeFile file in unsaid.take(_unreadNamed)) {
      (reasons[unreadStateWords(file.state, l10n)] ??= <KnowledgeFile>[]).add(
        file,
      );
    }
    return <Widget>[
      Text(l10n.filesFitUnread, style: text.titleSmall),
      for (final MapEntry(key: String why, value: List<KnowledgeFile> files)
          in reasons.entries) ...<Widget>[
        Text(why, style: text.bodySmall),
        for (final KnowledgeFile file in files)
          NamedFile(file: file, client: client),
      ],
      if (unsaid.length > _unreadNamed)
        Text(l10n.filesUnreadMore(unsaid.length - _unreadNamed)),
    ];
  }

  String? _doubt(AppLocalizations l10n) => switch (answer.unsure) {
    final KnowledgeUnsure unsure => doubtWords(unsure.reason, l10n),
    null => null,
  };

  /// Why the search went by words only; before the end of the preparing nothing is wrong.
  static String? _wordsOnly(AppLocalizations l10n, KnowledgeFailure? why) =>
      switch (why?.kind) {
        null => null,
        KnowledgeFailureKind.nothingUnderstood ||
        KnowledgeFailureKind.meaningChanged => l10n.filesWordsOnlyYet,
        _ => l10n.filesWordsOnly,
      };

  List<String> _lines(AppLocalizations l10n) {
    final KnowledgeFound? found = answer.found;
    final String withheld = answer.withheld
        .map((KnowledgeFile file) => nameWords(nameOf(file.path)))
        .join(', ');
    return <String>[
      if (answer.running && answer.text.isEmpty)
        found == null ? l10n.filesSearching : l10n.filesWriting,
      if (answer.stopped) l10n.shared.chatStopped,
      if (answer.cut) l10n.filesCut,
      if (answer.end?.evidence.isNotEmpty ?? false) l10n.filesCompare,
      if (answer.silent) l10n.filesSilent,
      if (answer.unproven) l10n.filesUnproven,
      if (answer.needsModel)
        modelMissing ? l10n.filesNeedsModel : l10n.filesModelThere,
      ?_wordsOnly(l10n, found?.wordsOnly),
      if (withheld.isNotEmpty) l10n.filesWithheld(withheld),
    ];
  }
}
