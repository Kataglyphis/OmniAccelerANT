import 'package:anthology/Widgets/Chat/chat_message_list.dart';
import 'package:anthology/Widgets/Chat/chat_entry.dart';
import 'package:anthology/Widgets/Status/status_widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/files/files_words.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/files/source_tile.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/l10n/shared_words.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_chat.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_client.dart';
import 'package:omni_accelerant/src/rust/api/knowledge.dart';
import 'package:omni_accelerant/src/rust/api/text.dart' show TextFinishReason;

const String _sourceLink = '#source-';

final RegExp _numbers = RegExp(r'\[(\d+(?:\s*,\s*\d+)*)\](?!\()');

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
  const AnswerList({super.key, required this.chat, required this.reading});

  final KnowledgeChat chat;

  /// Files still wait to be read, so an answer may come later.
  final bool reading;

  @override
  State<AnswerList> createState() => _AnswerListState();
}

class _AnswerListState extends State<AnswerList> {
  final ScrollController _scroll = ScrollController();
  final GlobalKey _newest = GlobalKey();

  /// The source a number led to: which answer, and which of its places.
  (int, int)? _marked;
  bool _follows = true;

  /// The page itself moves the list just now, not the reader.
  bool _moving = false;
  int _seen = 0;

  @override
  void didUpdateWidget(AnswerList old) {
    super.didUpdateWidget(old);
    final int asked = widget.chat.answers.length;
    if (asked != _seen) {
      _seen = asked;
      _follows = true;
      _marked = null;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _showNewest());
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
    if (number == null) return;
    _follows = false;
    setState(() => _marked = (answer, number));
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
    final (int, int)? marked = _marked;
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
            : linkSources(answer.text, answer.found?.places.length ?? 0),
        streaming: answer.running,
      ),
      onLink: (String link) => _followLink(index, link),
      footer: _Footer(
        answer: answer,
        client: widget.chat.client,
        marked: marked != null && marked.$1 == index ? marked.$2 : null,
      ),
    );
  }
}

/// Under an answer: how far it is, what to keep in mind about it, and what it is from.
class _Footer extends StatelessWidget {
  const _Footer({
    required this.answer,
    required this.client,
    required this.marked,
  });

  final FileAnswer answer;
  final KnowledgeClient client;
  final int? marked;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final TextTheme text = Theme.of(context).textTheme;
    final KnowledgeFound? found = answer.found;
    final KnowledgeFailure? failure = answer.failure;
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
          for (final String line in _lines(l10n))
            Text(line, style: text.bodySmall),
          if (found != null) ...<Widget>[
            if (found.places.isNotEmpty)
              Text(l10n.filesSources, style: text.titleSmall),
            for (final (int index, KnowledgePlace place)
                in found.places.indexed)
              SourceTile(
                key: ValueKey<int>(index),
                number: index + 1,
                place: place,
                client: client,
                marked: marked == index + 1,
              ),
            if (found.byName.isNotEmpty)
              Text(l10n.filesNameFits, style: text.titleSmall),
            for (final KnowledgeFile file in found.byName)
              NamedFile(file: file, client: client),
          ],
        ],
      ),
    );
  }

  List<String> _lines(AppLocalizations l10n) {
    final KnowledgeFound? found = answer.found;
    final TextFinishReason? finish = answer.end?.finishReason;
    return <String>[
      if (answer.running && answer.text.isEmpty)
        found == null ? l10n.filesSearching : l10n.filesWriting,
      if (answer.stopped) l10n.shared.chatStopped,
      if (finish == TextFinishReason.length) l10n.filesCut,
      if (answer.silent) l10n.filesSilent,
      if (answer.unproven) l10n.filesUnproven,
      if (found?.wordsOnly != null) l10n.filesWordsOnly,
      if (found != null && found.withheld.isNotEmpty)
        l10n.filesWithheld(
          found.withheld
              .map((KnowledgeFile file) => nameOf(file.path))
              .join(', '),
        ),
    ];
  }
}
