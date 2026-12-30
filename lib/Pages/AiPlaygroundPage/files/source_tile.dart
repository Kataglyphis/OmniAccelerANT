import 'package:anthology/Theme/kataglyphis_brand.dart' show kataglyphisCorners;
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/Pages/AiPlaygroundPage/files/files_words.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/l10n/shared_words.dart';
import 'package:omni_accelerant/src/knowledge/knowledge_client.dart';
import 'package:omni_accelerant/src/rust/api/knowledge.dart';

/// How the answer writes a source's number; the tile shows the same.
String sourceMark(int number) => '[$number]';

/// One place an answer is from: the file, its page and date, and what stands there, as plain text.
class SourceTile extends StatefulWidget {
  const SourceTile({
    super.key,
    required this.number,
    required this.place,
    required this.client,
    this.marked = false,
  });

  /// The number the answer names it by.
  final int number;
  final KnowledgePlace place;
  final KnowledgeClient client;

  /// The reader tapped this number in the answer.
  final bool marked;

  @override
  State<SourceTile> createState() => _SourceTileState();
}

class _SourceTileState extends State<SourceTile> {
  /// About three lines on a phone; the rest comes on request.
  static const int _short = 120;
  static final RegExp _gaps = RegExp(r'\s+');

  late bool _whole = widget.marked;

  @override
  void didUpdateWidget(SourceTile old) {
    super.didUpdateWidget(old);
    if (!widget.marked || old.marked) return;
    _whole = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Scrollable.ensureVisible(context, alignment: 0.5);
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final KnowledgePlace place = widget.place;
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
              Text(
                // A letterhead's empty lines would fill the short form.
                _whole ? place.excerpt : place.excerpt.replaceAll(_gaps, ' '),
                maxLines: _whole ? null : 3,
                overflow: _whole ? null : TextOverflow.ellipsis,
              ),
              Wrap(
                children: <Widget>[
                  _ShowFile(file: place.file, client: widget.client),
                  if (place.excerpt.length > _short)
                    TextButton(
                      onPressed: () => setState(() => _whole = !_whole),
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
        Expanded(child: Text(nameOf(file.path), style: style)),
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
        file.source,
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
