import 'package:anthology/Theme/kataglyphis_brand.dart' show kataglyphisCorners;
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/files/files_words.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/files/marked_text.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/l10n/shared_words.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_client.dart';
import 'package:omni_accelerant/src/rust/api/knowledge.dart';

/// How the answer writes a source's number; the tile shows the same.
String sourceMark(int number) => '[$number]';

/// One place an answer is from: the file, its page and date, and what stands there, as plain text with the lines marked
/// that the answer comes from.
class SourceTile extends StatefulWidget {
  const SourceTile({
    super.key,
    required this.number,
    required this.place,
    required this.client,
    this.evidence,
    this.marked = false,
    this.onOpened,
  });

  /// The number the answer names it by.
  final int number;
  final KnowledgePlace place;
  final KnowledgeClient client;

  /// The lines here that the answer comes from; known once it has ended.
  final KnowledgeEvidence? evidence;

  /// The reader tapped this number in the answer.
  final bool marked;

  /// The reader wants to see all of the excerpt.
  final VoidCallback? onOpened;

  @override
  State<SourceTile> createState() => SourceTileState();
}

/// Public for the list around it, which brings [markInView] into view.
class SourceTileState extends State<SourceTile> {
  /// About three lines on a phone; the rest comes on request.
  static const int _short = 120;

  final GlobalKey _text = GlobalKey();
  late bool _whole = widget.marked;

  /// What the reader had open when the answer brought another part of the text. It stays, with that part below it.
  String? _read;

  MarkedText get _excerpt {
    final KnowledgeEvidence? evidence = widget.evidence;
    if (evidence == null) return MarkedText(widget.place.excerpt);
    final MarkedText shown = MarkedText(evidence.excerpt, evidence.marks);
    return switch (_read) {
      final String read => shown.below(read),
      null => shown,
    };
  }

  /// The opened text and where its first marked line is in it; null without one.
  (RenderBox, Rect)? get markInView {
    final RenderObject? text = _text.currentContext?.findRenderObject();
    // The short form has another box around its text, and shows its marks anyway.
    if (text is! RenderMarker) return null;
    return switch (text.firstMark) {
      final Rect mark => (text, mark),
      null => null,
    };
  }

  @override
  void didUpdateWidget(SourceTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    final String read = oldWidget.place.excerpt;
    if (_whole &&
        oldWidget.evidence == null &&
        (widget.evidence?.excerpt ?? read) != read) {
      _read = read;
    }
    if (widget.marked && !oldWidget.marked) _whole = true;
  }

  void _turn() {
    setState(() {
      _whole = !_whole;
      _read = null;
    });
    if (_whole) widget.onOpened?.call();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final KnowledgePlace place = widget.place;
    final MarkedText excerpt = _excerpt;
    // Larger letters fill the few lines sooner.
    final double size = MediaQuery.textScalerOf(context).scale(14) / 14;
    return Semantics(
      container: true,
      label: l10n.filesSource(widget.number),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: kataglyphisCorners,
          border: Border.all(
            color: widget.marked ? scheme.primary : scheme.outlineVariant,
            width: widget.marked ? 2 : 1,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 4,
            children: <Widget>[
              _FileLine(file: place.file, number: widget.number),
              _FileFacts(file: place.file, page: place.page, also: place.also),
              // A list names files too whose text nobody knows.
              if (excerpt.text.isNotEmpty)
                MarkedExcerpt(excerpt, key: _text, whole: _whole),
              Wrap(
                children: <Widget>[
                  _ShowFile(file: place.file, client: widget.client),
                  if (excerpt.text.length * size > _short)
                    TextButton(
                      onPressed: _turn,
                      child: Text(_whole ? l10n.filesLess : l10n.filesMore),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A file that fits by its name alone.
class NamedFile extends StatelessWidget {
  const NamedFile({super.key, required this.file, required this.client});

  final KnowledgeFile file;
  final KnowledgeClient client;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      _FileLine(file: file),
      _FileFacts(file: file),
      Align(
        alignment: Alignment.centerLeft,
        child: _ShowFile(file: file, client: client),
      ),
    ],
  );
}

class _FileLine extends StatelessWidget {
  const _FileLine({required this.file, this.number});

  final KnowledgeFile file;
  final int? number;

  @override
  Widget build(BuildContext context) {
    final TextStyle? style = Theme.of(context).textTheme.titleSmall;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: <Widget>[
        if (number case final int number)
          ExcludeSemantics(child: Text(sourceMark(number), style: style))
        else
          ExcludeSemantics(child: Icon(fileKindIcon(file.kind), size: 20)),
        Expanded(child: Text(nameWords(nameOf(file.path)), style: style)),
      ],
    );
  }
}

class _FileFacts extends StatelessWidget {
  const _FileFacts({required this.file, this.page, this.also = 0});

  final KnowledgeFile file;
  final int? page;
  final int also;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final ThemeData theme = Theme.of(context);
    return Text(
      <String>[
        if (page case final int page) l10n.filesPage(page),
        DateFormat.yMMMd(
          l10n.localeName,
        ).format(DateTime.fromMillisecondsSinceEpoch(file.modifiedMs.round())),
        nameWords(file.source),
        if (also > 0) l10n.filesAlso(also),
      ].join(' · '),
      style: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}

/// Opens the file where that is safe; a program, a web page or a file with macros shows only its folder.
class _ShowFile extends StatelessWidget {
  const _ShowFile({required this.file, required this.client});

  final KnowledgeFile file;
  final KnowledgeClient client;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    return TextButton(
      onPressed: () => _show(context, l10n),
      child: Text(file.mayOpen ? l10n.filesOpen : l10n.filesShowFolder),
    );
  }

  Future<void> _show(BuildContext context, AppLocalizations l10n) async {
    final ScaffoldMessengerState? messenger = ScaffoldMessenger.maybeOf(
      context,
    );
    String? refusal;
    try {
      await client.show(file.id);
    } on KnowledgeFailure catch (failure) {
      refusal = describeKnowledgeFailure(failure, l10n);
    } on Object {
      refusal = l10n.shared.fileActionFailed;
    }
    if (refusal != null) {
      messenger?.showSnackBar(SnackBar(content: Text(refusal)));
    }
  }
}
