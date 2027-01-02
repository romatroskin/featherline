import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import '../core/contrast.dart';
import '../core/highlight.dart';
import '../core/markdown.dart';
import 'components.dart' as kit show Pressable;
import 'marks.dart';
import 'motion.dart' as kit show Unfold;
import 'strings.dart';
import 'text_selection.dart';
import 'tokens.dart';

/// Text written in markdown, shown in the app's own type and colours:
/// headings, bold and italic, code, links, lists, task lists, quotes, tables
/// and images.
///
/// ```dart
/// Markdown(issue.body, onLink: openLink)
/// ```
///
/// The text can be selected and copied unless [selectable] is false.
///
/// A link calls [onLink] with its address when tapped; without [onLink],
/// links are coloured but do nothing. Wide code and tables scroll sideways,
/// so the text never overflows its column.
///
/// Where `@ada` and `#123` lead depends on the app, so they are words
/// unless it says:
///
/// ```dart
/// Markdown(
///   comment.body,
///   names: (String name) => 'https://github.com/$name',
///   numbers: (int number) => 'https://github.com/$repo/issues/$number',
///   onLink: openLink,
/// )
/// ```
class Markdown extends StatefulWidget {
  /// Shows [data], written in Markdown.
  const Markdown(
    this.data, {
    super.key,
    this.onLink,
    this.lineBreaks = true,
    this.selectable = true,
    this.names,
    this.numbers,
  });

  /// The address `@name` links to, given the name (`ada`, or
  /// `team/name`), or null for one that stays a word.
  final String? Function(String name)? names;

  /// The address `#123` links to, given the number, or null for one that
  /// stays a word.
  final String? Function(int number)? numbers;

  /// Whether the text can be selected and copied: by a long press with
  /// handles and a menu where text is selected by touch, by dragging with a
  /// mouse elsewhere. Pass false for a short label that should not be.
  final bool selectable;

  /// The markdown text.
  final String data;

  /// Called with a link's address when it is tapped.
  final ValueChanged<String>? onLink;

  /// Whether a line end inside a paragraph starts a new line, as in comments
  /// and chat. Pass false for a document whose lines are wrapped by hand.
  final bool lineBreaks;

  @override
  State<Markdown> createState() => _MarkdownState();
}

class _MarkdownState extends State<Markdown> {
  late List<MdBlock> _blocks = _read();
  final List<TapGestureRecognizer> _taps = <TapGestureRecognizer>[];

  /// Where each footnote is, by its number, for the mark that leads to it.
  final Map<int, GlobalKey> _notes = <int, GlobalKey>{};

  /// Brings the note with that number into view.
  void _toNote(int number) {
    final BuildContext? note = _notes[number]?.currentContext;
    if (note == null) {
      return;
    }
    final bool still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    Scrollable.ensureVisible(
      note,
      alignment: 0.1,
      duration: still ? Duration.zero : TokenTheme.of(context).motion,
      curve: Curves.easeOut,
    );
  }

  final FocusNode _selection = FocusNode(debugLabel: 'Markdown selection');

  @override
  void didUpdateWidget(Markdown old) {
    super.didUpdateWidget(old);
    // Where names and numbers lead is usually written in place, and so
    // is another function each time: only whether there is one is looked at.
    if (old.data != widget.data ||
        old.lineBreaks != widget.lineBreaks ||
        (old.names == null) != (widget.names == null) ||
        (old.numbers == null) != (widget.numbers == null)) {
      _blocks = _read();
    }
  }

  List<MdBlock> _read() =>
      parseMarkdown(widget.data, lineBreaks: widget.lineBreaks, names: widget.names, numbers: widget.numbers);

  @override
  void reassemble() {
    super.reassemble();
    // A hot reload may have changed how markdown is read.
    _blocks = _read();
  }

  @override
  void dispose() {
    _dropTaps();
    _selection.dispose();
    super.dispose();
  }

  void _dropTaps() {
    for (final TapGestureRecognizer tap in _taps) {
      tap.dispose();
    }
    _taps.clear();
  }

  @override
  Widget build(BuildContext context) {
    // Each build makes its links anew; the ones before go with their text.
    _dropTaps();
    final Tokens tokens = TokenTheme.of(context);
    final Widget content = _column(context, tokens, _blocks, tokens.textStyle(TextKind.body), tokens.size(Gap.md));
    if (!widget.selectable) {
      return content;
    }
    final FeatherlineStrings strings = FeatherlineStrings.of(context);
    return DefaultSelectionStyle(
      selectionColor: tokens.primary.withValues(alpha: 0.3),
      cursorColor: tokens.primary,
      child: SelectableRegion(
        focusNode: _selection,
        selectionControls: SelectionHandles(tokens.primary),
        magnifierConfiguration: textLens(tokens),
        contextMenuBuilder: (BuildContext _, SelectableRegionState region) =>
            SelectionMenu.reading(region: region, tokens: tokens, strings: strings),
        child: content,
      ),
    );
  }

  Widget _column(BuildContext context, Tokens tokens, List<MdBlock> blocks, TextStyle base, double gap) {
    final List<Widget> children = <Widget>[];
    for (final MdBlock block in blocks) {
      if (children.isNotEmpty) {
        children.add(SizedBox(height: gap));
      }
      children.add(_block(context, tokens, block, base));
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: children);
  }

  Widget _block(BuildContext context, Tokens tokens, MdBlock block, TextStyle base) {
    switch (block) {
      case MdHeading(:final int level, :final List<MdSpan> spans):
        final double scale = switch (level) {
          1 => 1.5,
          2 => 1.3,
          3 => 1.15,
          _ => 1.0,
        };
        final TextStyle style = base.copyWith(
          fontSize: base.fontSize! * scale,
          fontWeight: level <= 2 ? FontWeight.w700 : FontWeight.w600,
        );
        return Semantics(header: true, child: _text(tokens, spans, style, align: block.align));
      case MdParagraph(:final List<MdSpan> spans):
        if (spans.isNotEmpty && spans.every((MdSpan s) => s.image != null || s.lineBreak || s.text.trim().isEmpty)) {
          final List<MdSpan> pictures = <MdSpan>[
            for (final MdSpan span in spans)
              if (span.image != null) span,
          ];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              for (int i = 0; i < pictures.length; i++) ...<Widget>[
                if (i > 0) SizedBox(height: tokens.size(Gap.sm)),
                _picture(tokens, pictures[i], base, align: block.align),
              ],
            ],
          );
        }
        return _text(tokens, spans, base, align: block.align);
      case MdCode(:final String text, :final String? language):
        final Color wash = tokens.muted.withValues(alpha: 0.12);
        // The parts are worked out once for a block, not on every build.
        final List<CodePart> parts = _codeParts[block] ??= highlightCode(text, language);
        return DecoratedBox(
          decoration: BoxDecoration(color: wash, borderRadius: BorderRadius.circular(tokens.radius)),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.all(tokens.size(Gap.md)),
            child: parts.length == 1 && parts.single.kind == CodeKind.plain
                ? Text(text, style: _mono(base), softWrap: false)
                : Text.rich(
                    TextSpan(
                      style: _mono(base),
                      children: <InlineSpan>[
                        for (final CodePart part in parts)
                          TextSpan(
                            text: part.text,
                            style: _codeStyle(part.kind, tokens, base, Color.alphaBlend(wash, tokens.background)),
                          ),
                      ],
                    ),
                    softWrap: false,
                  ),
          ),
        );
      case MdQuote(:final List<MdBlock> blocks):
        return DecoratedBox(
          decoration: BoxDecoration(
            border: BorderDirectional(start: BorderSide(color: tokens.border, width: 3)),
          ),
          child: Padding(
            padding: EdgeInsetsDirectional.only(start: tokens.size(Gap.md)),
            child: _column(context, tokens, blocks, base.copyWith(color: tokens.muted), tokens.size(Gap.sm)),
          ),
        );
      case MdDetails(:final List<MdSpan> summary, :final List<MdBlock> blocks, :final bool open):
        return _Fold(
          label: summary.map((MdSpan s) => s.text).join(),
          summary: _text(tokens, summary, base.copyWith(fontWeight: FontWeight.w600)),
          startOpen: open,
          gap: tokens.size(Gap.sm),
          child: _column(context, tokens, blocks, base, tokens.size(Gap.sm)),
        );
      case MdList(:final List<MdItem> items, :final bool ordered, :final int start, :final bool notes):
        final double gap = tokens.size(Gap.sm);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            for (int i = 0; i < items.length; i++) ...<Widget>[
              if (i > 0) SizedBox(height: gap),
              Row(
                // A footnote is found by the mark that leads to it.
                key: notes ? _notes.putIfAbsent(start + i, GlobalKey.new) : null,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  if (items[i].checked != null)
                    _Tick(items[i].checked!, tokens, base)
                  else
                    ExcludeSemantics(
                      excluding: !ordered,
                      child: Text(ordered ? '${start + i}.' : '\u2022', style: base),
                    ),
                  SizedBox(width: tokens.size(Gap.sm)),
                  Expanded(child: _column(context, tokens, items[i].blocks, base, gap)),
                ],
              ),
            ],
          ],
        );
      case MdRule():
        return SizedBox(height: 1, child: ColoredBox(color: tokens.border));
      case MdTable(:final List<List<MdSpan>> header, :final List<List<List<MdSpan>>> rows):
        Widget cell(List<MdSpan> spans, TextStyle style) => ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 240),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: tokens.size(Gap.md), vertical: tokens.size(Gap.sm)),
            child: _text(tokens, spans, style),
          ),
        );
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Table(
            defaultColumnWidth: const IntrinsicColumnWidth(),
            border: TableBorder.all(color: tokens.border),
            children: <TableRow>[
              TableRow(
                children: <Widget>[
                  for (final List<MdSpan> spans in header) cell(spans, base.copyWith(fontWeight: FontWeight.w600)),
                ],
              ),
              for (final List<List<MdSpan>> row in rows)
                TableRow(children: <Widget>[for (final List<MdSpan> spans in row) cell(spans, base)]),
            ],
          ),
        );
    }
  }

  Widget _text(Tokens tokens, List<MdSpan> spans, TextStyle base, {MdAlign? align}) => Text.rich(
    TextSpan(style: base, children: <InlineSpan>[for (final MdSpan span in spans) _span(tokens, span, base)]),
    textAlign: switch (align) {
      MdAlign.center => TextAlign.center,
      MdAlign.end => TextAlign.end,
      MdAlign.start || null => null,
    },
  );

  InlineSpan _span(Tokens tokens, MdSpan span, TextStyle base) {
    if (span.lineBreak) {
      return const TextSpan(text: '\n');
    }
    // A picture among words is shown as a link to it, by its description.
    final String? link = span.link ?? span.image;
    final String text = span.image != null && span.text.isEmpty ? span.image! : span.text;
    TextStyle style = span.code ? _mono(base).copyWith(backgroundColor: tokens.muted.withValues(alpha: 0.14)) : base;
    if (span.bold) {
      style = style.copyWith(fontWeight: FontWeight.w700);
    }
    if (span.small) {
      style = style.copyWith(fontSize: (style.fontSize ?? 14) * 0.82);
    }
    if (span.italic) {
      style = style.copyWith(fontStyle: FontStyle.italic);
    }
    final double? scale = span.scale;
    if (scale != null) {
      style = style.copyWith(fontSize: (style.fontSize ?? 14) * scale);
    }
    final int? asked = span.color;
    if (asked != null) {
      // As written: a link below still takes the link's colour.
      style = style.copyWith(color: Color(asked));
    }
    final ValueChanged<String>? onLink = widget.onLink;
    // A footnote's mark leads to its note, in this text: the app is not asked.
    final int? note = link != null && link.startsWith('#note-') ? int.tryParse(link.substring(6)) : null;
    final bool tappable = note != null || (link != null && onLink != null);
    if (link != null) {
      style = style.copyWith(color: tokens.primary);
    }
    final List<TextDecoration> lines = <TextDecoration>[
      if (span.strike) TextDecoration.lineThrough,
      if (tappable) TextDecoration.underline,
    ];
    if (lines.isNotEmpty) {
      style = style.copyWith(decoration: TextDecoration.combine(lines), decorationColor: style.color);
    }
    TapGestureRecognizer? tap;
    if (tappable) {
      tap = TapGestureRecognizer()..onTap = note != null ? () => _toNote(note) : () => onLink!(link!);
      _taps.add(tap);
    }
    final TextSpan words = TextSpan(text: text, style: style, recognizer: tap);
    if (span.raised || span.lowered) {
      // Words above or below the line: set at the top or the foot of it.
      // Numbers have raised and lowered letters of their own instead.
      return WidgetSpan(
        alignment: span.raised ? PlaceholderAlignment.top : PlaceholderAlignment.bottom,
        child: Text.rich(words),
      );
    }
    return words;
  }

  Widget _picture(Tokens tokens, MdSpan span, TextStyle base, {MdAlign? align}) {
    final Widget described = _text(tokens, <MdSpan>[span], base, align: align);
    return Align(
      alignment: switch (align) {
        MdAlign.center => AlignmentDirectional.center,
        MdAlign.end => AlignmentDirectional.centerEnd,
        MdAlign.start || null => AlignmentDirectional.centerStart,
      },
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 360),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(tokens.radius),
          child: Image.network(
            span.image!,
            fit: BoxFit.contain,
            semanticLabel: span.text.isEmpty ? null : span.text,
            excludeFromSemantics: span.text.isEmpty,
            // A picture that cannot be shown is named instead.
            errorBuilder: (BuildContext context, Object error, StackTrace? stack) => described,
          ),
        ),
      ),
    );
  }

  /// The parts of each code block shown so far, by the block itself.
  static final Expando<List<CodePart>> _codeParts = Expando<List<CodePart>>();

  /// How a part of some code is written: in a colour of the theme, when
  /// that colour can be read on the block's background ([under]), and as
  /// the rest of the code otherwise.
  static TextStyle? _codeStyle(CodeKind kind, Tokens tokens, TextStyle base, Color under) {
    final Color? colour = switch (kind) {
      CodeKind.plain => null,
      CodeKind.comment => tokens.muted,
      CodeKind.string || CodeKind.added => tokens.success,
      CodeKind.number => tokens.warning,
      CodeKind.keyword || CodeKind.name => tokens.primary,
      CodeKind.removed => tokens.danger,
    };
    if (colour == null || contrastRatio(colour.toARGB32(), under.toARGB32()) < minimumTextContrast) {
      return null;
    }
    return TextStyle(color: colour);
  }

  static TextStyle _mono(TextStyle base) => base.copyWith(
    fontFamily: 'Menlo',
    // Menlo on Apple devices, Consolas on Windows, and the system's own
    // monospace elsewhere. On Android "Courier New" names a serif face, so
    // it comes last.
    fontFamilyFallback: const <String>['SF Mono', 'Consolas', 'monospace', 'Roboto Mono', 'Courier New'],
    fontSize: base.fontSize! * 0.9,
  );
}

/// The box of a task item, ticked or not.
class _Tick extends StatelessWidget {
  const _Tick(this.checked, this.tokens, this.base);

  final bool checked;
  final Tokens tokens;
  final TextStyle base;

  @override
  Widget build(BuildContext context) {
    final double line = MediaQuery.textScalerOf(context).scale(base.fontSize!) * (base.height ?? 1.3);
    final double side = line * 0.62;
    return Semantics(
      checked: checked,
      child: SizedBox(
        width: side,
        height: line,
        child: Center(
          child: CustomPaint(
            size: Size.square(side),
            painter: _TickPainter(checked, tokens.primary, tokens.muted, tokens.onPrimary),
          ),
        ),
      ),
    );
  }
}

class _TickPainter extends CustomPainter {
  const _TickPainter(this.checked, this.fill, this.outline, this.mark);

  final bool checked;
  final Color fill;
  final Color outline;
  final Color mark;

  @override
  void paint(Canvas canvas, Size size) {
    final RRect box = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(size.width * 0.2));
    if (!checked) {
      canvas.drawRRect(
        box.deflate(0.75),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = outline,
      );
      return;
    }
    canvas.drawRRect(box, Paint()..color = fill);
    final Path tick = Path()
      ..moveTo(size.width * 0.24, size.height * 0.52)
      ..lineTo(size.width * 0.43, size.height * 0.70)
      ..lineTo(size.width * 0.77, size.height * 0.32);
    canvas.drawPath(
      tick,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * 0.13
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = mark,
    );
  }

  @override
  bool shouldRepaint(_TickPainter old) =>
      old.checked != checked || old.fill != fill || old.outline != outline || old.mark != mark;
}

/// A part of the text that folds away under a line that is always shown.
class _Fold extends StatefulWidget {
  const _Fold({
    required this.label,
    required this.summary,
    required this.startOpen,
    required this.gap,
    required this.child,
  });

  /// The summary's words, for a screen reader.
  final String label;
  final Widget summary;
  final bool startOpen;
  final double gap;
  final Widget child;

  @override
  State<_Fold> createState() => _FoldState();
}

class _FoldState extends State<_Fold> {
  late bool _open = widget.startOpen;

  void _toggle() => setState(() => _open = !_open);

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      Semantics(
        button: true,
        expanded: _open,
        label: widget.label,
        onTap: _toggle,
        excludeSemantics: true,
        child: kit.Pressable(
          onTap: _toggle,
          builder: (BuildContext context, _) => Row(
            children: <Widget>[
              // The arrow points along the line when shut, and down when open.
              Transform.rotate(angle: _open ? 0 : -math.pi / 2, child: const Mark(MarkKind.down)),
              SizedBox(width: widget.gap),
              Expanded(child: widget.summary),
            ],
          ),
        ),
      ),
      kit.Unfold(open: _open, <Widget>[
        Padding(
          padding: EdgeInsetsDirectional.only(start: 14 + widget.gap, top: widget.gap),
          child: widget.child,
        ),
      ]),
    ],
  );
}
