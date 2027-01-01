import 'dart:ui' show BoxHeightStyle;

import 'package:flutter/rendering.dart' show RenderParagraph, RenderProxyBox;
import 'package:material_ui/material_ui.dart';
import 'package:omni_accelerant/l10n/app_localizations.dart';
import 'package:omni_accelerant/src/rust/api/knowledge.dart';

/// A text with the lines in it that an answer comes from.
@immutable
class MarkedText {
  MarkedText(
    this.text, [
    Iterable<KnowledgeMark> marks = const <KnowledgeMark>[],
  ]) : marks = _inOrder(marks, text.length);

  final String text;

  /// Where the lines stand, in UTF-16 units as the core counts them, in their order.
  final List<KnowledgeMark> marks;

  static final RegExp _gaps = RegExp(r'\s+');

  /// A mark outside the text would end the page, so it is left out.
  static List<KnowledgeMark> _inOrder(
    Iterable<KnowledgeMark> marks,
    int length,
  ) {
    final List<KnowledgeMark> kept = <KnowledgeMark>[];
    int from = 0;
    for (final KnowledgeMark mark in marks) {
      if (mark.start < from || mark.end <= mark.start || mark.end > length) {
        continue;
      }
      kept.add(mark);
      from = mark.end;
    }
    return kept;
  }

  /// The same text under [other], which has no marks.
  MarkedText below(String other) {
    final String before = '$other\n\n';
    return MarkedText('$before$text', <KnowledgeMark>[
      for (final KnowledgeMark mark in marks)
        KnowledgeMark(
          start: before.length + mark.start,
          end: before.length + mark.end,
        ),
    ]);
  }

  /// Without line ends: a letterhead's empty lines would fill the short form.
  MarkedText onOneLine() {
    int moved(int at) => text.substring(0, at).replaceAll(_gaps, ' ').length;
    return MarkedText(text.replaceAll(_gaps, ' '), <KnowledgeMark>[
      for (final KnowledgeMark mark in marks)
        KnowledgeMark(start: moved(mark.start), end: moved(mark.end)),
    ]);
  }

  /// The marked lines with [lead] letters before each of them at most, and what follows the last one; "…" stands for
  /// what is left out.
  MarkedText around({required int lead}) {
    final StringBuffer kept = StringBuffer();
    final List<KnowledgeMark> moved = <KnowledgeMark>[];
    int at = 0;
    for (final KnowledgeMark mark in marks) {
      if (mark.start - at <= lead) {
        kept.write(text.substring(at, mark.start));
      } else {
        // From the next word on, for a cut may also fall into a picture of two units.
        final int space = text.indexOf(' ', mark.start - lead - 1);
        kept
          ..write(at == 0 ? '… ' : ' … ')
          ..write(
            space < 0 || space >= mark.start
                ? ''
                : text.substring(space + 1, mark.start),
          );
      }
      final int start = kept.length;
      kept.write(text.substring(mark.start, mark.end));
      moved.add(KnowledgeMark(start: start, end: kept.length));
      at = mark.end;
    }
    kept.write(text.substring(at));
    return MarkedText(kept.toString(), moved);
  }

  /// The text up to the end of its last mark, and a sign that more follows.
  String get toLastMark {
    final int end = marks.last.end;
    return end == text.length ? text : '${text.substring(0, end)} …';
  }

  /// The text as it stands there; for each marked line a screen reader hears [said].
  TextSpan span(String Function(String line) said) {
    final List<InlineSpan> parts = <InlineSpan>[];
    int at = 0;
    for (final KnowledgeMark mark in marks) {
      final String line = text.substring(mark.start, mark.end);
      parts
        ..add(TextSpan(text: text.substring(at, mark.start)))
        ..add(TextSpan(text: line, semanticsLabel: said(line)));
      at = mark.end;
    }
    return TextSpan(children: parts..add(TextSpan(text: text.substring(at))));
  }
}

/// What lies under a marked line, as from a text marker.
Color markGround(ColorScheme scheme) =>
    Color.alphaBlend(scheme.secondary.withValues(alpha: 0.24), scheme.surface);

/// What stands in a file, as plain text: all of it or a few lines, and in these the marked ones are always in view.
class MarkedExcerpt extends StatelessWidget {
  const MarkedExcerpt(this.excerpt, {super.key, required this.whole});

  final MarkedText excerpt;
  final bool whole;

  static const int _lines = 3;

  /// How many letters may stand before a mark: as many as fit, so that the short form is no lower with marks than without.
  static const List<int> _leads = <int>[320, 240, 180, 130, 90, 60, 40, 20, 0];

  /// A marked paragraph on a phone with large letters may take more lines than others, but not the whole page.
  static const int _most = 8;

  @override
  Widget build(BuildContext context) {
    if (whole) return _text(context, excerpt);
    final MarkedText line = excerpt.onOneLine();
    if (line.marks.isEmpty) return _text(context, line, _lines);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints box) {
        MarkedText shown = line;
        int needed = _linesOf(context, shown, box.maxWidth);
        for (final int lead in _leads) {
          if (needed <= _lines) break;
          shown = line.around(lead: lead);
          needed = _linesOf(context, shown, box.maxWidth);
        }
        return _text(context, shown, needed.clamp(_lines, _most));
      },
    );
  }

  Widget _text(BuildContext context, MarkedText shown, [int? lines]) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return _Marker(
      marks: shown.marks,
      ground: markGround(scheme),
      line: scheme.secondary,
      child: Text.rich(
        shown.span(AppLocalizations.of(context)!.filesMarked),
        maxLines: lines,
        overflow: lines == null ? null : TextOverflow.ellipsis,
      ),
    );
  }

  /// How many lines [shown] takes up to the end of its last mark.
  static int _linesOf(BuildContext context, MarkedText shown, double width) {
    final TextStyle style = DefaultTextStyle.of(context).style;
    final TextPainter painter = TextPainter(
      text: TextSpan(
        text: shown.toLastMark,
        // As [Text] draws it for somebody who set bold letters: those are wider.
        style: MediaQuery.boldTextOf(context)
            ? style.merge(const TextStyle(fontWeight: FontWeight.bold))
            : style,
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      locale: Localizations.maybeLocaleOf(context),
    )..layout(maxWidth: width);
    final int lines = painter.computeLineMetrics().length;
    painter.dispose();
    return lines;
  }
}

/// Marks lines of the text in [child] as a pen does, with a line under them for whoever does not see the colour. The
/// letters stay as they are, so a mark that comes late moves nothing; the underline of a text would hide its commas.
class _Marker extends SingleChildRenderObjectWidget {
  const _Marker({
    required this.marks,
    required this.ground,
    required this.line,
    required Text super.child,
  });

  final List<KnowledgeMark> marks;
  final Color ground;
  final Color line;

  @override
  RenderMarker createRenderObject(BuildContext context) =>
      RenderMarker(marks, ground, line);

  @override
  void updateRenderObject(BuildContext context, RenderMarker renderObject) =>
      renderObject.mark(marks, ground, line);
}

/// The text of a [MarkedExcerpt] with the marks behind it.
class RenderMarker extends RenderProxyBox {
  RenderMarker(this._marks, this._ground, this._line);

  static const double _thick = 2;

  List<KnowledgeMark> _marks;
  Color _ground;
  Color _line;

  void mark(List<KnowledgeMark> marks, Color ground, Color line) {
    _marks = marks;
    _ground = ground;
    _line = line;
    markNeedsPaint();
  }

  /// The text itself: where a person can select it, a box for the mouse lies around it.
  RenderParagraph? get paragraph {
    RenderBox? box = child;
    while (box is RenderProxyBox) {
      box = box.child;
    }
    return box is RenderParagraph ? box : null;
  }

  List<Rect> _boxes(KnowledgeMark mark) => <Rect>[
    if (paragraph case final RenderParagraph text)
      for (final TextBox box in text.getBoxesForSelection(
        TextSelection(baseOffset: mark.start, extentOffset: mark.end),
        boxHeightStyle: BoxHeightStyle.max,
      ))
        box.toRect(),
  ];

  /// Where the first marked line is in this text; null without one.
  Rect? get firstMark => _marks.isEmpty
      ? null
      : _boxes(
          _marks.first,
        ).fold(null, (Rect? all, Rect box) => all?.expandToInclude(box) ?? box);

  @override
  void paint(PaintingContext context, Offset offset) {
    final Canvas canvas = context.canvas;
    for (final Rect box in _marks.expand(_boxes)) {
      final Rect at = box.shift(offset);
      canvas
        ..drawRect(at, Paint()..color = _ground)
        ..drawRect(
          Rect.fromLTRB(at.left, at.bottom - _thick, at.right, at.bottom),
          Paint()..color = _line,
        );
    }
    super.paint(context, offset);
  }
}
