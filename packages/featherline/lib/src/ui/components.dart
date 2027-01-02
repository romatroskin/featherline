import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/rendering.dart' show FlexParentData, RenderAbstractViewport, RenderFlex;
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' hide Column, Icon, Image, Page, Row, Text;
import 'package:flutter/widgets.dart' as fl;

import '../composed/button.dart';
import '../composed/message.dart';
import '../composed/spinner.dart';
import '../core/form.dart';
import '../core/paged.dart';
import '../core/reactive.dart';
import '../core/resource.dart';
import '../core/reveal.dart';
import 'marks.dart';
import 'screen_scroll.dart';
import 'strings.dart';
import 'style.dart';
import 'text_selection.dart';
import 'tokens.dart';
import 'watch.dart';

/// Marks a component that takes up the space left over in a [Page] or
/// [Column], such as a list.
abstract interface class Fills {}

/// A component that can be one part of a [Scroll] and still build its rows
/// only as they come into view, such as a list.
abstract interface class ScrollPart {
  /// This component as a part of a scroll.
  Widget asSliver(BuildContext context);
}

/// The smallest comfortable touch target, in logical pixels.
const double _minTarget = 48;

/// How long built-in transitions take here: the tokens' duration, or none
/// when the device asks for reduced motion.
Duration _motion(BuildContext context) =>
    (MediaQuery.maybeDisableAnimationsOf(context) ?? false) ? Duration.zero : TokenTheme.of(context).motion;

/// Cross-fades between the states of something that loads: waiting, failed,
/// and showing data. [kind] names the state; the fade runs when it changes,
/// not when the data inside a state does.
///
/// [tall] is whether there is a height to fill. Where there is none, as in
/// a page that scrolls, the states are as tall as what they show.
Widget _fadeBetween(BuildContext context, String kind, Widget child, {bool tall = true}) {
  return AnimatedSwitcher(
    duration: _motion(context),
    layoutBuilder: (Widget? current, List<Widget> previous) => Stack(
      fit: tall ? StackFit.expand : StackFit.passthrough,
      alignment: AlignmentDirectional.topStart,
      children: <Widget>[...previous, ?current],
    ),
    child: KeyedSubtree(key: ValueKey<String>(kind), child: child),
  );
}

/// Whether [child] takes the room that is left: a list does, and so does a
/// column with a list in it, however deep.
bool _fills(Widget child) => child is Fills || (child is Column && child.children.any(_fills));

/// The children of a row or a column, each taking the room it should. The
/// space between them is the row's or the column's own `spacing`, so that
/// nothing is built for it.
List<Widget> _layOut(List<Widget> children, Axis axis) {
  final out = <Widget>[];
  for (final Widget child in children) {
    if (axis == Axis.vertical ? _fills(child) : child is Fills) {
      out.add(Expanded(child: child));
    } else if (axis == Axis.horizontal && child is Text) {
      // Text in a row takes the room that is left and wraps, instead of
      // running off the edge when a translation is longer.
      out.add(Flexible(child: child));
    } else if (axis == Axis.horizontal && child is Column) {
      // A column in a row takes the room that is left. Its children stretch
      // across it, which needs a width to stretch to.
      out.add(Expanded(child: child));
    } else {
      out.add(child);
    }
  }
  return out;
}

/// One part of a [Text.rich]: some words, and how they differ from the
/// words around them.
class Span {
  /// [text], with [look] over the look of the whole.
  const Span(this.text, {this.look});

  /// The words.
  final String text;

  /// What differs from the text around: a weight, a colour, a size.
  final TextLook? look;
}

/// Text in one of the app's text roles.
class Text extends StatelessWidget {
  /// Text showing [data] in the look of [kind].
  const Text(this.data, {super.key, this.kind = TextKind.body, this.color, this.maxLines, this.look, this.align})
    : spans = null;

  /// Words that do not all look the same, in one run of text that wraps as
  /// one:
  ///
  /// ```dart
  /// Text.rich([
  ///   Span('Fly '),
  ///   Span('further', look: TextLook(weight: FontWeight.w800, ink: .primary)),
  ///   Span(' this spring.'),
  /// ])
  /// ```
  ///
  /// Each [Span] takes the look of the whole, with its own on top. For a
  /// link inside a sentence, use `Markdown`.
  const Text.rich(
    List<Span> this.spans, {
    super.key,
    this.kind = TextKind.body,
    this.color,
    this.maxLines,
    this.look,
    this.align,
  }) : data = '';

  /// The words to show.
  final String data;

  /// The role of the text, which decides its size, weight and colour.
  final TextKind kind;

  /// Overrides the role's colour.
  final Color? color;

  /// Limits the text to this many lines, ending with an ellipsis.
  final int? maxLines;

  /// The parts of a [Text.rich], each with its look. Null for plain text.
  final List<Span>? spans;

  /// A look of the app's own, over the kind's: a size, a weight, the room
  /// between letters. See [TextLook].
  final TextLook? look;

  /// Which side the lines keep to. Left out, the start.
  final TextAlign? align;

  @override
  Widget build(BuildContext context) {
    final Tokens tokens = TokenTheme.of(context);
    final TextLook? look = this.look;
    TextStyle style = tokens.textStyle(kind);
    if (look != null) {
      style = look.over(style, tokens);
    }
    // As heavy as the style it sits in says, unless its own look says.
    final TextScope? around = TextScope.maybeOf(context);
    if (around?.weight != null && look?.weight == null) {
      style = style.copyWith(fontWeight: around!.weight);
    }
    // In capitals where the look says, or the style around it, or the
    // kind's look in the theme.
    final bool capitals = look?.uppercase ?? around?.uppercase ?? tokens.texts.of(kind)?.uppercase ?? false;
    final List<Span>? spans = this.spans;
    if (spans != null) {
      return fl.Text.rich(
        TextSpan(
          children: <InlineSpan>[
            for (final Span span in spans)
              TextSpan(
                text: (span.look?.uppercase ?? capitals) ? span.text.toUpperCase() : span.text,
                style: span.look?.over(const TextStyle(), tokens),
              ),
          ],
        ),
        style: color == null ? style : style.copyWith(color: color),
        textAlign: align,
        textScaler: (look?.scales ?? true) ? null : TextScaler.noScaling,
        maxLines: maxLines,
        overflow: maxLines == null ? null : TextOverflow.ellipsis,
      );
    }
    return fl.Text(
      capitals ? data.toUpperCase() : data,
      style: color == null ? style : style.copyWith(color: color),
      textAlign: align,
      textScaler: (look?.scales ?? true) ? null : TextScaler.noScaling,
      maxLines: maxLines,
      overflow: maxLines == null ? null : TextOverflow.ellipsis,
    );
  }
}

/// Children stacked top to bottom with even spacing.
class Column extends StatelessWidget {
  /// Children one under another, [gap] apart.
  const Column(this.children, {super.key, this.gap = Gap.md, this.align = CrossAxisAlignment.stretch});

  /// What is stacked, from top to bottom.
  final List<Widget> children;

  /// The space between children.
  final Gap gap;

  /// How children sit across the column; they fill its width unless given.
  final CrossAxisAlignment align;

  @override
  Widget build(BuildContext context) {
    final bool fills = children.any(_fills);
    // A column with a list in it may sit where its height is not limited:
    // in a card on a page that scrolls. There the list is as tall as its
    // rows: [_RenderColumn] sees to that as it is laid out.
    return _ColumnFlex(
      crossAxisAlignment: align,
      mainAxisSize: fills ? MainAxisSize.max : MainAxisSize.min,
      spacing: TokenTheme.of(context).size(gap),
      children: _layOut(children, Axis.vertical),
    );
  }
}

/// A column whose lists fill the room that is left where there is a
/// height, and are as tall as their rows where there is none.
class _ColumnFlex extends Flex {
  const _ColumnFlex({
    required super.crossAxisAlignment,
    required super.spacing,
    required super.children,
    super.mainAxisSize,
    this.room,
    this.foot = 0,
  }) : super(direction: Axis.vertical);

  /// The height of the room this column scrolls in, for a page: see
  /// [_RenderColumn.room].
  final double? room;

  /// Room left under the last child when the column scrolls.
  final double foot;

  @override
  RenderFlex createRenderObject(BuildContext context) => _RenderColumn(
    crossAxisAlignment: crossAxisAlignment,
    mainAxisSize: mainAxisSize,
    textDirection: getEffectiveTextDirection(context),
    textBaseline: textBaseline,
    spacing: spacing,
    room: room,
    foot: foot,
  );

  @override
  void updateRenderObject(BuildContext context, covariant _RenderColumn renderObject) {
    super.updateRenderObject(context, renderObject);
    renderObject
      ..room = room
      ..foot = foot;
  }
}

class _RenderColumn extends RenderFlex {
  _RenderColumn({
    required super.crossAxisAlignment,
    super.mainAxisSize,
    super.textDirection,
    super.textBaseline,
    super.spacing,
    double? room,
    double foot = 0,
  }) : _room = room,
       _foot = foot,
       super(direction: Axis.vertical);

  /// The least height a list is left with before the column gives up
  /// keeping it in the room and scrolls as a whole.
  static const double _least = 160;

  /// The height of the room the column is in, when it is a page's own and
  /// sits in the page's scroll, where its height has no limit.
  ///
  /// While what does not fill leaves a list at least [_least], the column
  /// is as tall as the room: the list fills what is left and scrolls, and
  /// the rest stays. On a screen too short for that, everything is as tall
  /// as it is and the page scrolls as one.
  double? get room => _room;
  double? _room;
  set room(double? value) {
    if (value != _room) {
      _room = value;
      markNeedsLayout();
    }
  }

  /// Room left under the last child when the column scrolls.
  double get foot => _foot;
  double _foot;
  set foot(double value) {
    if (value != _foot) {
      _foot = value;
      markNeedsLayout();
    }
  }

  /// What the column is laid out in, when that is not what it was given.
  BoxConstraints? _as;

  @override
  BoxConstraints get constraints => _as ?? super.constraints;

  /// Runs [layout] with no child asking for the room that is left.
  T _asTallAsTheyAre<T>(T Function() layout) {
    final List<(FlexParentData, int?)> asked = <(FlexParentData, int?)>[];
    for (RenderBox? child = firstChild; child != null; child = childAfter(child)) {
      final FlexParentData data = child.parentData! as FlexParentData;
      if (data.flex != null) {
        asked.add((data, data.flex));
        data.flex = null;
      }
    }
    try {
      return layout();
    } finally {
      for (final (FlexParentData data, int? flex) in asked) {
        data.flex = flex;
      }
    }
  }

  @override
  void performLayout() {
    final BoxConstraints given = constraints;
    if (given.hasBoundedHeight) {
      super.performLayout();
      return;
    }
    final double? room = _room;
    bool shares = false;
    for (RenderBox? child = firstChild; child != null; child = childAfter(child)) {
      shares = shares || ((child.parentData! as FlexParentData).flex ?? 0) > 0;
    }
    if (shares && room != null && room.isFinite) {
      _as = given.copyWith(minHeight: room, maxHeight: room);
      try {
        super.performLayout();
      } finally {
        _as = null;
      }
      bool enough = true;
      for (RenderBox? child = firstChild; child != null; child = childAfter(child)) {
        if (((child.parentData! as FlexParentData).flex ?? 0) > 0 && child.size.height < _least) {
          enough = false;
        }
      }
      if (enough) {
        return;
      }
    }
    _asTallAsTheyAre(super.performLayout);
    if (_foot > 0) {
      size = given.constrain(Size(size.width, size.height + _foot));
    }
  }

  @override
  Size computeDryLayout(covariant BoxConstraints constraints) => constraints.hasBoundedHeight
      ? super.computeDryLayout(constraints)
      : _asTallAsTheyAre(() => super.computeDryLayout(constraints));

  @override
  double? computeDryBaseline(covariant BoxConstraints constraints, TextBaseline baseline) =>
      constraints.hasBoundedHeight
      ? super.computeDryBaseline(constraints, baseline)
      : _asTallAsTheyAre(() => super.computeDryBaseline(constraints, baseline));
}

/// Children side by side with even spacing. Wrap a child in [Expanded] to
/// let it take the remaining width.
class Row extends StatelessWidget {
  /// Children side by side, [gap] apart. With `wrap`, they go on to further
  /// lines when the row runs out of room.
  const Row(this.children, {super.key, this.gap = Gap.sm, this.align = CrossAxisAlignment.center, this.wrap = false});

  /// What is placed, from the start of the row to its end.
  final List<Widget> children;

  /// The space between children, and between lines when wrapping.
  final Gap gap;

  /// How children sit across the row; they are centred unless given.
  final CrossAxisAlignment align;

  /// Whether children that do not fit go on to further lines, for a row of
  /// things whose number or width is not known ahead: labels, chips, tags.
  final bool wrap;

  @override
  Widget build(BuildContext context) {
    final double space = TokenTheme.of(context).size(gap);
    if (wrap) {
      return fl.Wrap(
        spacing: space,
        runSpacing: space,
        crossAxisAlignment: switch (align) {
          CrossAxisAlignment.start => WrapCrossAlignment.start,
          CrossAxisAlignment.end => WrapCrossAlignment.end,
          _ => WrapCrossAlignment.center,
        },
        children: children,
      );
    }
    // A row may sit where its width is not limited, such as the trailing
    // end of a tile. There it wraps its children instead of filling a width
    // that does not exist: [_RenderRow] sees to that as it is laid out, so
    // that nothing has to be built again to find out.
    return _RowFlex(crossAxisAlignment: align, spacing: space, children: _layOut(children, Axis.horizontal));
  }
}

/// A row that fills its width where it has one, and is as wide as its
/// children where it has none.
class _RowFlex extends Flex {
  const _RowFlex({required super.crossAxisAlignment, required super.spacing, required super.children})
    : super(direction: Axis.horizontal);

  @override
  RenderFlex createRenderObject(BuildContext context) => _RenderRow(
    crossAxisAlignment: crossAxisAlignment,
    textDirection: getEffectiveTextDirection(context),
    textBaseline: textBaseline,
    spacing: spacing,
  );
}

class _RenderRow extends RenderFlex {
  _RenderRow({required super.crossAxisAlignment, super.textDirection, super.textBaseline, super.spacing});

  /// Runs [layout] with no child asking for "the room that is left" where
  /// [given] has no limit to its width: there is no such room to share,
  /// and Flutter refuses to lay out a row that asks for it.
  T _whereBounded<T>(BoxConstraints given, T Function() layout) {
    if (given.hasBoundedWidth) {
      return layout();
    }
    final List<(FlexParentData, int?)> asked = <(FlexParentData, int?)>[];
    for (RenderBox? child = firstChild; child != null; child = childAfter(child)) {
      final FlexParentData data = child.parentData! as FlexParentData;
      if (data.flex != null) {
        asked.add((data, data.flex));
        data.flex = null;
      }
    }
    try {
      return layout();
    } finally {
      for (final (FlexParentData data, int? flex) in asked) {
        data.flex = flex;
      }
    }
  }

  @override
  void performLayout() => _whereBounded(constraints, () {
    super.performLayout();
    // Text in a row may take a share of the room that is left, and wraps
    // when it needs it. A short text does not need its share, and what it
    // leaves would lie empty beside it while a `Spacer` or an `Expanded`
    // in the same row could use it: `Row([Text('Total'), Spacer(),
    // Text('€360')])` would put the price two thirds along, not at the
    // end. So what was offered a share and did not fill it is laid out
    // again at its own width, and what stretches gets the rest.
    bool stretches = false;
    final List<(FlexParentData, int?)> spare = <(FlexParentData, int?)>[];
    for (RenderBox? child = firstChild; child != null; child = childAfter(child)) {
      final FlexParentData data = child.parentData! as FlexParentData;
      if (data.flex == null || data.flex == 0) {
        continue;
      }
      if (data.fit == FlexFit.tight) {
        stretches = true;
      } else if (child.size.width < child.constraints.maxWidth - 0.5) {
        spare.add((data, data.flex));
      }
    }
    if (!stretches || spare.isEmpty) {
      return;
    }
    for (final (FlexParentData data, _) in spare) {
      data.flex = null;
    }
    try {
      super.performLayout();
    } finally {
      for (final (FlexParentData data, int? flex) in spare) {
        data.flex = flex;
      }
    }
  });

  @override
  Size computeDryLayout(covariant BoxConstraints constraints) =>
      _whereBounded(constraints, () => super.computeDryLayout(constraints));

  @override
  double? computeDryBaseline(covariant BoxConstraints constraints, TextBaseline baseline) =>
      _whereBounded(constraints, () => super.computeDryBaseline(constraints, baseline));
}

/// Shows the controls below it as if they were held down, focused from
/// the keyboard or under the pointer, without anyone doing so.
///
/// This is for galleries and pictures, which show every state of a
/// component at once. Plume's states sheet is made with it. Everything
/// built on [Pressable] follows it; a control that is switched off does
/// not, since it has none of these states.
///
/// ```dart
/// PressPreview(hovered: true, child: Chip('Honey', onTap: () {}))
/// ```
class PressPreview extends InheritedWidget {
  /// Shows the controls in [child] in the given states.
  const PressPreview({
    super.key,
    this.pressed = false,
    this.focused = false,
    this.hovered = false,
    required super.child,
  });

  /// Whether the controls show as held down.
  final bool pressed;

  /// Whether the controls show as focused from the keyboard.
  final bool focused;

  /// Whether the controls show as under the pointer.
  final bool hovered;

  /// The preview in effect at [context], if there is one.
  static PressPreview? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<PressPreview>();

  @override
  bool updateShouldNotify(PressPreview old) =>
      pressed != old.pressed || focused != old.focused || hovered != old.hovered;
}

/// Something that can be tapped, focused and activated from the keyboard,
/// with a touch target of at least 48 by 48.
///
/// This is what [Button], [Check] and [Tile] are made of. Build your own
/// components on it and they get the same behaviour: the hand cursor, Enter
/// and Space to activate, a dimmed look while pressed or disabled, and a
/// target large enough to hit.
///
/// ```dart
/// class Chip extends StatelessWidget {
///   const Chip(this.label, {super.key, required this.onTap});
///
///   final String label;
///   final VoidCallback? onTap;
///
///   @override
///   Widget build(BuildContext context) => Pressable(
///     label: label,
///     onTap: onTap,
///     builder: (context, press) => Box(press: press, style: const Style(radius: 999), [Text(label, kind: .caption)]),
///   );
/// }
/// ```
class Pressable extends StatefulWidget {
  /// A control that calls [onTap], drawn by [builder] from its state.
  const Pressable({
    super.key,
    required this.onTap,
    required this.builder,
    this.label,
    this.selected,
    this.checked,
    this.toggled,
  });

  /// Whether it is ticked, for something that is: a tick box of your own.
  /// A screen reader then says it is one, and the style's `selected:` look
  /// applies while it is ticked.
  final bool? checked;

  /// Whether it is on, for something that is switched: a switch of your
  /// own.
  final bool? toggled;

  /// With [label]: whether this is the chosen one of several, such as a tab.
  /// Announced to screen readers. Leave it out for an ordinary button.
  final bool? selected;

  /// What a tap does. Null disables the component.
  final VoidCallback? onTap;

  /// Draws the component for what is going on with it: pressed, focused,
  /// hovered or disabled.
  final Widget Function(BuildContext context, Press press) builder;

  /// When given, the component is announced as a button with this name and
  /// what [builder] draws is treated as decoration. Leave it out when the
  /// content already describes itself.
  final String? label;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> with SingleTickerProviderStateMixin {
  bool _down = false;
  bool _focused = false;
  bool _hovered = false;

  /// What fades the control while it is held. Made at the first press: a
  /// list builds many controls, and most of them are never pressed.
  AnimationController? _fade;
  double _fadeTo = 1;
  bool _built = false;

  static const Duration _fadeTime = Duration(milliseconds: 90);

  /// How much of the control shows: all of it at rest, less while held, and
  /// less again when it is switched off.
  Animation<double> _showing(bool enabled, bool down) {
    final double target = !enabled ? 0.45 : (down ? 0.6 : 1);
    final AnimationController? fade = _fade;
    if (fade == null) {
      if (target == 1) {
        _fadeTo = 1;
        return kAlwaysCompleteAnimation;
      }
      // Faded as it first appears: it starts that way. Later, it eases.
      final AnimationController made = AnimationController(
        vsync: this,
        duration: _fadeTime,
        value: _built ? _fadeTo : target,
      );
      _fade = made;
      _fadeTo = target;
      if (made.value != target) {
        made.animateTo(target);
      }
      return made;
    }
    if (target != _fadeTo) {
      _fadeTo = target;
      fade.animateTo(target);
    }
    return fade;
  }

  @override
  void dispose() {
    _fade?.dispose();
    super.dispose();
  }

  void _setDown(bool value) {
    if (_down != value) {
      setState(() => _down = value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final Widget built = _build(context);
    _built = true;
    return built;
  }

  Widget _build(BuildContext context) {
    final VoidCallback? onTap = widget.onTap;
    final bool enabled = onTap != null;
    final String? label = widget.label;
    if (label != null) {
      return Semantics(
        // A tick box or a switch is said as one, not as a button.
        button: widget.checked == null && widget.toggled == null,
        checked: widget.checked,
        toggled: widget.toggled,
        enabled: enabled,
        selected: widget.selected,
        label: label,
        onTap: onTap,
        excludeSemantics: true,
        child: _detector(context, onTap, enabled),
      );
    }
    return _detector(context, onTap, enabled);
  }

  Widget _detector(BuildContext context, VoidCallback? onTap, bool enabled) {
    // A gallery can show a control as if it were held, focused or under
    // the pointer. A control that is switched off shows none of them.
    final PressPreview? shown = enabled ? PressPreview.maybeOf(context) : null;
    final bool down = _down || (shown?.pressed ?? false);
    return FocusableActionDetector(
      enabled: enabled,
      mouseCursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onShowFocusHighlight: (bool value) => setState(() => _focused = value),
      onShowHoverHighlight: (bool value) => setState(() => _hovered = value),
      actions: <Type, Action<Intent>>{
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            onTap?.call();
            return null;
          },
        ),
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        onTapDown: enabled ? (_) => _setDown(true) : null,
        onTapUp: enabled ? (_) => _setDown(false) : null,
        onTapCancel: enabled ? () => _setDown(false) : null,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: _minTarget, minHeight: _minTarget),
          child: FadeTransition(
            opacity: _showing(enabled, down),
            child: widget.builder(
              context,
              // A control that says it is selected also looks it: its style's
              // `selected:` look applies with nothing more written.
              Press(
                pressed: down,
                focused: _focused || (shown?.focused ?? false),
                hovered: _hovered || (shown?.hovered ?? false),
                enabled: enabled,
                selected: widget.selected ?? widget.checked ?? widget.toggled ?? false,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// What a [Box] is filled with.
enum BoxFill {
  /// Nothing is drawn behind the content.
  none,

  /// The colour of raised surfaces. The default.
  surface,

  /// The colour behind everything.
  background,

  /// The app's main colour, with text on it in the matching colour.
  primary,
}

/// A padded, rounded area in the app's colours: the body of a card, a chip
/// or any component you write yourself. Its children are laid out like a
/// [Column].
///
/// The named options cover the common cases. For anything else give it a
/// [style]; inside a [Pressable], pass on [press] so the style's hovered,
/// pressed and focused looks apply.
class Box extends StatelessWidget {
  /// A surface holding [children] one under another.
  const Box(
    this.children, {
    super.key,
    this.fill = BoxFill.surface,
    this.outlined = false,
    this.padding = Gap.md,
    this.gap = Gap.sm,
    this.style,
    this.press = const Press(),
    this.center = false,
  });

  /// Whether the children sit in the middle of the box, as a label does in
  /// a button, instead of at its top leading corner.
  final bool center;

  /// What the box holds, from top to bottom.
  final List<Widget> children;

  /// The background.
  final BoxFill fill;

  /// Whether a thin line is drawn round it.
  final bool outlined;

  /// Space between the edge and the content.
  final Gap padding;

  /// Space between children.
  final Gap gap;

  /// The exact look, laid over the options above and the app's box style.
  final Style? style;

  /// What is going on with the component this box draws.
  final Press press;

  @override
  Widget build(BuildContext context) {
    final Tokens tokens = TokenTheme.of(context);
    final Style look = Style(
      fill: switch (fill) {
        .none => Tint.none,
        .surface => Tint.surface,
        .background => Tint.background,
        .primary => Tint.primary,
      },
      // Text drawn on the brand colour uses the colour made for it.
      ink: fill == BoxFill.primary ? Tint.onPrimary : null,
      border: outlined ? Tint.border : null,
      padX: padding,
      padY: padding,
      gap: gap,
    ).merge(tokens.styles.box).merge(style);
    final Widget content = _ColumnFlex(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: center ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      spacing: tokens.size(look.at(press).gap ?? gap),
      children: _layOut(children, Axis.vertical),
    );
    return styled(
      context: context,
      style: look,
      press: press,
      duration: _motion(context),
      // In the middle of whatever room the box is given, and no bigger than
      // its content where it is given none: a centred box in a wrapping row
      // is as wide as its words.
      child: center ? Center(widthFactor: 1, heightFactor: 1, child: content) : content,
    );
  }
}

/// How prominent a [Button] is.
enum ButtonKind {
  /// The main action of a screen: filled with the main colour.
  primary,

  /// Any other action: quieter than [primary].
  secondary,

  /// An action that deletes or cannot be undone.
  danger,
}

/// One choice out of a few, shown as a list of options with the chosen one
/// marked. Bound to a piece of state, like [Input].
///
/// ```dart
/// final sort = state(Sort.newest);
///
/// Choose(sort, label: 'Sort by', options: {
///   Sort.newest: 'Newest first',
///   Sort.oldest: 'Oldest first',
/// })
/// ```
class Choose<T> extends StatelessWidget {
  /// A choice among [options], bound to [value].
  const Choose(this.value, {super.key, required this.label, required this.options, this.enabled = true});

  /// The state holding the chosen option.
  final Cell<T> value;

  /// Shown above the options and announced with them.
  final String label;

  /// Every option with the text to show for it, in order.
  final Map<T, String> options;

  /// Whether the user can change the choice.
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final Tokens tokens = TokenTheme.of(context);
    return Semantics(
      container: true,
      label: label,
      explicitChildNodes: true,
      child: fl.Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          ExcludeSemantics(child: Text(label, kind: .caption)),
          // The options follow the state on their own; a component's build
          // is not tracked.
          Watch(() {
            final T chosen = value();
            return fl.Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                for (final MapEntry<T, String> option in options.entries)
                  MergeSemantics(
                    child: Semantics(
                      inMutuallyExclusiveGroup: true,
                      checked: option.key == chosen,
                      enabled: enabled,
                      child: Pressable(
                        onTap: enabled ? () => value.set(option.key) : null,
                        builder: (BuildContext context, Press press) => DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(tokens.radius),
                            border: tokens.focusRing(press.focused),
                          ),
                          child: fl.Row(
                            children: <Widget>[
                              AnimatedContainer(
                                duration: _motion(context),
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: tokens.background,
                                  border: Border.all(
                                    color: option.key == chosen ? tokens.primary : tokens.muted,
                                    width: option.key == chosen ? 7 : 2,
                                  ),
                                ),
                              ),
                              SizedBox(width: tokens.size(.sm)),
                              Flexible(child: Text(option.value)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          }),
        ],
      ),
    );
  }
}

/// An icon in the app's colours. Featherline ships no icon set of its own:
/// pass icon data from any icon package, such as `CupertinoIcons.add` from
/// `cupertino_icons`.
///
/// An icon that means something on its own needs a [label] for screen
/// readers. One that sits beside text saying the same thing does not.
class Icon extends StatelessWidget {
  /// An icon. Give [label] when it carries meaning a screen reader should say.
  const Icon(this.icon, {super.key, this.label, this.size = 24, this.color});

  /// The glyph to draw.
  final IconData icon;

  /// What screen readers announce, or null when the icon is decoration.
  final String? label;

  /// Width and height in logical pixels.
  final double size;

  /// Overrides the text colour.
  final Color? color;

  @override
  Widget build(BuildContext context) =>
      fl.Icon(icon, size: size, color: color ?? TokenTheme.of(context).text, semanticLabel: label);
}

/// A picture from the network or from the app's assets.
///
/// ```dart
/// Image('https://example.com/cover.jpg', label: 'Album cover', height: 180)
/// Image('assets/logo.png', label: null)   // decoration
/// ```
///
/// A source starting with `http` is loaded from the network; anything else
/// is an asset. While it loads, and if it cannot be loaded, a quiet
/// placeholder of the same size is shown instead of an error.
///
/// [label] is required so the decision is always made: text that describes
/// the picture for screen readers, or null when it is decoration.
class Image extends StatelessWidget {
  /// A picture loaded from [source].
  const Image(
    this.source, {
    super.key,
    required this.label,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.rounded = true,
    this.radius,
    this.placeholder = true,
  });

  /// Whether a quiet block stands in while the picture loads, and if it
  /// never comes. False draws nothing then, for a picture laid over
  /// something that should show through.
  final bool placeholder;

  /// Corner radius in logical pixels, instead of [Tokens.radius]. A large
  /// value with equal [width] and [height] makes a circle, for an avatar.
  final double? radius;

  /// A web address or an asset path.
  final String source;

  /// A description for screen readers, or null for decoration.
  final String? label;

  /// The width to draw at; the picture's own when not given.
  final double? width;

  /// The height to draw at; the picture's own when not given.
  final double? height;

  /// How the picture fills its box.
  final BoxFit fit;

  /// Whether the corners follow [Tokens.radius].
  final bool rounded;

  @override
  Widget build(BuildContext context) {
    final Tokens tokens = TokenTheme.of(context);
    Widget placeholder() => !this.placeholder
        ? const SizedBox.shrink()
        : SizedBox(
            width: width,
            height: height,
            // Seen against both the background and a surface, in light and dark.
            child: ColoredBox(color: tokens.muted.withValues(alpha: 0.18)),
          );
    final Widget picture = source.startsWith('http')
        ? fl.Image.network(
            source,
            width: width,
            height: height,
            fit: fit,
            excludeFromSemantics: true,
            errorBuilder: (_, _, _) => placeholder(),
            loadingBuilder: (_, Widget child, ImageChunkEvent? progress) => progress == null ? child : placeholder(),
          )
        : fl.Image.asset(
            source,
            width: width,
            height: height,
            fit: fit,
            excludeFromSemantics: true,
            errorBuilder: (_, _, _) => placeholder(),
          );
    final Widget clipped = rounded
        ? ClipRRect(borderRadius: BorderRadius.circular(radius ?? tokens.radius), child: picture)
        : picture;
    final String? label = this.label;
    return label == null ? ExcludeSemantics(child: clipped) : Semantics(image: true, label: label, child: clipped);
  }
}

/// What a text field is for. It picks the keyboard and, for a password,
/// hides what is typed.
enum InputKind {
  /// Any text.
  text,

  /// An email address: the email keyboard, and no corrections.
  email,

  /// A number: the number keyboard.
  number,

  /// A phone number: the phone keyboard.
  phone,

  /// A web address: the address keyboard, and no corrections.
  url,

  /// A password: what is typed is hidden and not corrected.
  password,
}

/// A text field bound to a piece of state. [label] is shown above the field
/// and announced by screen readers.
///
/// Given a form field (see `field`), it also shows the field's error
/// underneath once the user has left the field or tried to submit.
class Input extends StatefulWidget {
  /// A text field bound to [value].
  const Input(
    this.value, {
    super.key,
    required this.label,
    this.hint,
    this.kind = InputKind.text,
    this.lines = 1,
    this.onSubmit,
    this.style,
  }) : assert(lines >= 1, 'A field has at least one line.');

  /// Changes to the look of this field only.
  final Style? style;

  /// Called when the user presses Return, or the keyboard's Done key, in a
  /// field of one line: `Input(tokenField, label: ..., onSubmit:
  /// signInForm.action)`. Null does nothing, so a form that is busy or
  /// not ready is not sent twice.
  final VoidCallback? onSubmit;

  /// The state or form field holding the text.
  final Cell<String> value;

  /// Shown above the field, and what a screen reader says.
  final String label;

  /// Shown inside the field while it is empty.
  final String? hint;

  /// What the field is for.
  final InputKind kind;

  /// How many lines tall the field starts. With more than one, Return adds
  /// a line and the field grows with its text.
  final int lines;

  @override
  State<Input> createState() => _InputState();
}

class _InputState extends State<Input> implements TextSelectionGestureDetectorBuilderDelegate {
  late final TextEditingController _controller = TextEditingController(text: widget.value.peek());
  final FocusNode _focus = FocusNode();

  // Taps, double taps, long presses and drags on the field are handled by
  // Flutter's own text gesture logic, so the caret goes where the user taps
  // and the keyboard opens, with the conventions of each platform.
  late final TextSelectionGestureDetectorBuilder _gestures = TextSelectionGestureDetectorBuilder(delegate: this);

  /// Keeps the system's menu one and the same while it is asked for again,
  /// as on a second long press. A fresh one made while the last is still
  /// open is an error in Flutter.
  final GlobalKey _systemMenu = GlobalKey(debugLabel: 'system menu');

  @override
  final GlobalKey<EditableTextState> editableTextKey = GlobalKey<EditableTextState>();

  @override
  bool get forcePressEnabled => false;

  @override
  bool get selectionEnabled => true;
  Effect? _sync;

  // Whether the handles at the ends of the selection show. They follow a
  // selection made by touch, not one made from the keyboard.
  bool _handles = false;

  void _selectionChanged(TextSelection selection, SelectionChangedCause? cause) {
    final bool show =
        showsSelectionHandles &&
        _gestures.shouldShowSelectionToolbar &&
        cause != SelectionChangedCause.keyboard &&
        (cause == SelectionChangedCause.longPress ||
            cause == SelectionChangedCause.stylusHandwriting ||
            _controller.text.isNotEmpty);
    if (show != _handles) {
      setState(() => _handles = show);
    }
  }

  @override
  void initState() {
    super.initState();
    _focus.addListener(_focusChanged);
    _bind();
  }

  void _focusChanged() {
    // Leaving a form field the user has changed is the moment its error may
    // start to show. An untouched field stays quiet until submit.
    final Cell<String> value = widget.value;
    if (!_focus.hasFocus && value is Field<String> && value.peek() != value.initial) {
      value.touch();
    }
    setState(() {});
  }

  /// Keeps the field in step when the state changes from elsewhere.
  void _bind() {
    _sync?.dispose();
    _sync = effect(() {
      final String next = widget.value();
      if (_controller.text != next) {
        _controller.value = TextEditingValue(
          text: next,
          selection: TextSelection.collapsed(offset: next.length),
        );
      }
    });
  }

  @override
  void didUpdateWidget(Input oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.value, widget.value)) {
      _bind();
    }
  }

  @override
  void dispose() {
    _sync?.dispose();
    _focus.removeListener(_focusChanged);
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Watch(() => _field(context));

  Widget _field(BuildContext context) {
    final Tokens tokens = TokenTheme.of(context);
    final FeatherlineStrings strings = FeatherlineStrings.of(context);
    final TextStyle style = tokens.textStyle(.body);
    final String? hint = widget.hint;
    final Cell<String> value = widget.value;
    final String? error = value is Field<String> ? value.error : null;
    return fl.Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        ExcludeSemantics(child: Text(widget.label, kind: .caption)),
        SizedBox(height: tokens.size(.xs)),
        Semantics(
          label: widget.label,
          hint: hint,
          // What a screen reader's activate gesture does: give the field the
          // keyboard. The gestures below are found by touch only.
          onTap: () {
            _focus.requestFocus();
            editableTextKey.currentState?.requestKeyboard();
          },
          child: _gestures.buildGestureDetector(
            behavior: HitTestBehavior.opaque,
            child: styled(
              context: context,
              duration: _motion(context),
              press: Press(focused: _focus.hasFocus, invalid: error != null),
              style: const Style(
                fill: Tint.surface,
                border: Tint.border,
                focused: Style(border: Tint.primary, borderWidth: 2),
                invalid: Style(border: Tint.danger, borderWidth: 2),
              ).merge(tokens.styles.input).merge(widget.style),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: _minTarget),
                child: Padding(
                  // A field of several lines is taller than its text only by
                  // this padding, so the first line sits as far from the top
                  // edge as the text of a one-line field does.
                  padding: EdgeInsets.symmetric(
                    horizontal: tokens.size(.md),
                    vertical: widget.lines > 1
                        ? math.max(8, (_minTarget - style.fontSize! * (style.height ?? 1.3)) / 2)
                        : 0,
                  ),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Stack(
                      children: <Widget>[
                        if (hint != null)
                          ValueListenableBuilder<TextEditingValue>(
                            valueListenable: _controller,
                            builder: (_, TextEditingValue value, _) => value.text.isEmpty
                                ? ExcludeSemantics(child: Text(hint, color: tokens.muted, maxLines: 1))
                                : const SizedBox.shrink(),
                          ),
                        EditableText(
                          key: editableTextKey,
                          // The gesture builder above owns pointer input.
                          rendererIgnoresPointer: true,
                          // Copy, paste and friends use the system's own menu
                          // where the platform offers one (iOS).
                          contextMenuBuilder: (BuildContext _, EditableTextState field) =>
                              SystemContextMenu.isSupportedByField(field)
                              ? SystemContextMenu.editableText(key: _systemMenu, editableTextState: field)
                              : SelectionMenu(field: field, tokens: tokens, strings: strings),
                          // Handles at the ends of a selection, where text is
                          // selected by touch.
                          selectionControls: SelectionHandles(tokens.primary),
                          // A finger hides the caret it drags: a lens shows it.
                          magnifierConfiguration: textLens(tokens),
                          showSelectionHandles: _handles,
                          onSelectionChanged: _selectionChanged,
                          controller: _controller,
                          focusNode: _focus,
                          style: style,
                          cursorColor: tokens.primary,
                          backgroundCursorColor: tokens.muted,
                          selectionColor: tokens.primary.withValues(alpha: 0.3),
                          keyboardType: widget.lines > 1
                              ? TextInputType.multiline
                              : switch (widget.kind) {
                                  .text => TextInputType.text,
                                  .email => TextInputType.emailAddress,
                                  .number => const TextInputType.numberWithOptions(decimal: true, signed: true),
                                  .phone => TextInputType.phone,
                                  .url => TextInputType.url,
                                  .password => TextInputType.visiblePassword,
                                },
                          maxLines: widget.lines > 1 ? null : 1,
                          minLines: widget.lines > 1 ? widget.lines : null,
                          obscureText: widget.kind == InputKind.password && widget.lines == 1,
                          autocorrect: widget.kind == InputKind.text,
                          enableSuggestions: widget.kind == InputKind.text,
                          inputFormatters: <TextInputFormatter>[
                            if (widget.lines == 1) FilteringTextInputFormatter.singleLineFormatter,
                          ],
                          textInputAction: widget.lines > 1 ? TextInputAction.newline : TextInputAction.done,
                          onSubmitted: widget.lines > 1 ? null : (_) => widget.onSubmit?.call(),
                          onChanged: widget.value.set,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: _motion(context),
          alignment: AlignmentDirectional.topStart,
          child: error == null
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: EdgeInsets.only(top: tokens.size(.xs)),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Semantics(
                      liveRegion: true,
                      child: Text(error, kind: .caption, color: tokens.danger),
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}

/// A scrolling list built from data. Shows [empty] when there are no items.
///
/// For a list that loads page by page, use `paged(...).list(...)`, which
/// sets [onRefresh], [onEndReached] and [footer] for you.
class ListOf<T> extends StatelessWidget implements Fills, ScrollPart {
  /// A list showing each of [items] through [item].
  const ListOf(
    this.items,
    this.item, {
    super.key,
    this.empty,
    this.onRefresh,
    this.onEndReached,
    this.header,
    this.footer,
    this.reveal,
    this.section,
    this.sectionHeader,
    this.onMove,
  }) : _whenEmpty = null,
       assert(onMove == null || section == null, 'A list in sections cannot be reordered.');

  /// A list for [PagedList.list], which may have something of its own to
  /// show in place of the message of an empty list.
  const ListOf._paged(
    this.items,
    this.item, {
    this.empty,
    this.onRefresh,
    this.onEndReached,
    this.header,
    this.footer,
    this.reveal,
    this.section,
    this.sectionHeader,
    Widget? whenEmpty,
  }) : _whenEmpty = whenEmpty,
       onMove = null;

  /// Shown in place of [empty] when there are no items.
  final Widget? _whenEmpty;

  /// When set, the rows can be put in another order: a finger held on a
  /// row picks it up, and it is dropped where it is let go. Called with
  /// where the row was and where it is now, counted in the new order, so
  /// the list is changed with:
  ///
  /// ```dart
  /// ListOf(tasks(), taskRow, onMove: (from, to) {
  ///   final all = [...tasks()];
  ///   all.insert(to, all.removeAt(from));
  ///   tasks.set(all);
  /// })
  /// ```
  ///
  /// The rows are told apart by their items, so no two items may be equal.
  /// A screen reader is given "Move up" and "Move down" on each row. Not
  /// for a list in sections.
  final void Function(int from, int to)? onMove;

  /// Names the section an item belongs to. Items next to each other with
  /// the same name form a section under a heading that stays at the top
  /// while the section scrolls past. Sort the items by section first.
  ///
  /// ```dart
  /// ListOf(contacts, contactRow, section: (c) => c.name[0])
  /// ```
  final String Function(T item)? section;

  /// Draws a section's heading from its name, in place of the built-in one.
  final Widget Function(String name)? sectionHeader;

  /// Brings an item, or the end, into view when asked: `jump(item)` or
  /// `jump.end()` on a `reveal<T>()`. It works for rows that are far off
  /// and not built yet.
  final Reveal<T>? reveal;

  /// Shown above the first item, scrolling away with the list. Use it for
  /// what the list is about, such as the post above its comments.
  final Widget? header;

  /// The values to show, in order.
  final Iterable<T> items;

  /// Builds the row for one value.
  final Widget Function(T item) item;

  /// The message shown in place of an empty list. Defaults to a general
  /// one in the language in effect.
  final String? empty;

  /// When set, pulling the list down past its top runs this, and a spinner
  /// shows until it completes.
  final Future<void> Function()? onRefresh;

  /// Called when the last item comes into view. It may be called many
  /// times, so it should do nothing when there is nothing more to load.
  final VoidCallback? onEndReached;

  /// Shown after the last item, for example while more items load.
  final Widget? footer;

  // Where there is a height, the list fills it and scrolls. Where there is
  // none, as in a card on a page that scrolls, it is as tall as its rows
  // and scrolls with what it is in.
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (BuildContext context, BoxConstraints given) => _build(context, whole: !given.hasBoundedHeight),
  );

  /// The list. [whole] is whether it shows all its rows at once, with no
  /// scroll of its own.
  Widget _build(BuildContext context, {required bool whole}) {
    final List<T> list = items is List<T> ? items as List<T> : items.toList(growable: false);
    // There is nothing of its own to pull when it does not scroll.
    final Future<void> Function()? onRefresh = whole ? null : this.onRefresh;
    final FeatherlineStrings strings = FeatherlineStrings.of(context);
    final Widget? header = this.header;
    if (list.isEmpty && header != null) {
      // The header still shows; the message sits under it.
      final Tokens tokens = TokenTheme.of(context);
      final Widget scroller = ListView(
        shrinkWrap: whole,
        primary: whole ? false : null,
        physics: whole
            ? const NeverScrollableScrollPhysics()
            : onRefresh == null
            ? null
            : const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        padding: whole ? EdgeInsets.zero : EdgeInsets.only(bottom: tokens.size(.lg)),
        children: <Widget>[
          header,
          Padding(
            padding: EdgeInsets.symmetric(vertical: tokens.size(.lg)),
            child: Center(child: _whenEmpty ?? Text(empty ?? strings.nothingHere, color: tokens.muted)),
          ),
        ],
      );
      return onRefresh == null ? scroller : _PullToRefresh(onRefresh: onRefresh, child: scroller);
    }
    if (list.isEmpty && _whenEmpty != null) {
      return Center(child: _whenEmpty);
    }
    if (list.isEmpty) {
      final String empty = this.empty ?? strings.nothingHere;
      return onRefresh == null
          ? Message(empty)
          : Message(
              empty,
              action: strings.refresh,
              onAction: () {
                onRefresh();
              },
            );
    }
    final Tokens tokens = TokenTheme.of(context);
    final Widget? footer = this.footer;
    final ScrollPhysics? physics = whole
        ? const NeverScrollableScrollPhysics()
        : onRefresh == null
        ? null
        // Pulling past the top needs a list that can overscroll, on every
        // platform and even when its content is shorter than the screen.
        : const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());
    final bool? primary = whole ? false : null;

    final void Function(int from, int to)? onMove = this.onMove;
    Widget scrollerWith(ScrollController? controller, [Map<int, BuildContext>? rows]) {
      if (onMove != null) {
        assert(list.toSet().length == list.length, 'Two items of a list that can be reordered are equal.');
        return CustomScrollView(
          controller: controller,
          physics: physics,
          shrinkWrap: whole,
          primary: primary,
          slivers: <Widget>[
            if (header != null) SliverToBoxAdapter(child: header),
            SliverReorderableList(
              itemCount: list.length,
              onReorderItem: onMove,
              // What is carried is a card lifted off the list: on the
              // surface colour, which stands out from the page in the dark
              // too, a little wider than the rows so that its edge and its
              // shadow are whole, with the theme's corners.
              proxyDecorator: (Widget child, int index, Animation<double> animation) => Stack(
                clipBehavior: Clip.none,
                children: <Widget>[
                  Positioned(
                    left: -tokens.size(.sm),
                    right: -tokens.size(.sm),
                    top: 0,
                    bottom: 0,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: tokens.surface,
                        borderRadius: BorderRadius.circular(tokens.radius),
                        boxShadow: const <BoxShadow>[
                          BoxShadow(color: Color(0x1F000000), blurRadius: 2, offset: Offset(0, 1)),
                          BoxShadow(color: Color(0x2E000000), blurRadius: 24, offset: Offset(0, 8)),
                        ],
                      ),
                    ),
                  ),
                  child,
                  // The line under a row is not carried with it: a card
                  // has no line along its foot.
                  Positioned(left: 0, right: 0, bottom: 0, height: 1, child: ColoredBox(color: tokens.surface)),
                ],
              ),
              itemBuilder: (BuildContext context, int index) => ReorderableDelayedDragStartListener(
                key: ValueKey<T>(list[index]),
                index: index,
                // The whole row picks it up, the room beside its words too:
                // a row with nothing drawn there would let the finger
                // through. What a drag does, for a screen reader.
                child: MetaData(
                  behavior: HitTestBehavior.opaque,
                  child: Semantics(
                    customSemanticsActions: <CustomSemanticsAction, VoidCallback>{
                      if (index > 0) CustomSemanticsAction(label: strings.moveUp): () => onMove(index, index - 1),
                      if (index < list.length - 1)
                        CustomSemanticsAction(label: strings.moveDown): () => onMove(index, index + 1),
                    },
                    child: fl.Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        _rowAt(list, index, rows, whole: whole),
                        if (index < list.length - 1) _line(tokens),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (footer != null) SliverToBoxAdapter(child: footer),
            if (!whole) SliverPadding(padding: EdgeInsets.only(bottom: tokens.size(.lg))),
          ],
        );
      }
      if (section != null) {
        return CustomScrollView(
          controller: controller,
          physics: physics,
          shrinkWrap: whole,
          primary: primary,
          slivers: <Widget>[
            ..._slivers(context, list, rows, whole: whole),
            if (!whole) SliverPadding(padding: EdgeInsets.only(bottom: tokens.size(.lg))),
          ],
        );
      }
      return ListView.separated(
        controller: controller,
        physics: physics,
        shrinkWrap: whole,
        primary: primary,
        itemCount: list.length + (footer == null ? 0 : 1) + (header == null ? 0 : 1),
        padding: whole ? EdgeInsets.zero : EdgeInsets.only(bottom: tokens.size(.lg)),
        itemBuilder: (BuildContext context, int position) {
          if (header != null && position == 0) {
            return header;
          }
          final int index = position - (header == null ? 0 : 1);
          if (index == list.length) {
            return footer!;
          }
          return _rowAt(list, index, rows, whole: whole);
        },
        // No line between the header and the first item.
        separatorBuilder: (_, int position) =>
            header != null && position == 0 ? const SizedBox.shrink() : _line(tokens),
      );
    }

    final Reveal<T>? reveal = this.reveal;
    final Widget scroller = reveal == null
        ? scrollerWith(null)
        : _Revealer<T>(reveal: reveal, items: list, motion: _motion(context), builder: scrollerWith);
    return onRefresh == null ? scroller : _PullToRefresh(onRefresh: onRefresh, child: scroller);
  }

  Widget _rowAt(List<T> list, int index, Map<int, BuildContext>? rows, {bool whole = false}) {
    final VoidCallback? onEndReached = this.onEndReached;
    final bool last = index == list.length - 1 && onEndReached != null;
    if (last && !whole) {
      // Deferred: loading more changes state, which must not happen while
      // the list is being built.
      scheduleMicrotask(onEndReached);
    }
    // Rows are built later than the screen, as they scroll into view, so
    // each one follows the state it reads on its own. Without this a row
    // would not update when, say, the item shown beside the list changes.
    final T value = list[index];
    Widget row = Watch(() => item(value));
    if (last && whole) {
      // Every row is built at once here, so the last being built says
      // nothing: the end is reached when it comes into sight.
      row = _WhenSeen(onSeen: onEndReached, child: row);
    }
    return rows == null ? row : _RowPlace(index: index, rows: rows, child: row);
  }

  static Widget _line(Tokens tokens) => SizedBox(height: 1, child: ColoredBox(color: tokens.border));

  /// The header, the rows (in sections, if any) and the footer, as parts of
  /// a scroll.
  List<Widget> _slivers(BuildContext context, List<T> list, Map<int, BuildContext>? rows, {bool whole = false}) {
    final Tokens tokens = TokenTheme.of(context);
    final Widget? header = this.header;
    final Widget? footer = this.footer;
    final String Function(T item)? section = this.section;
    final Widget Function(String name)? sectionHeader = this.sectionHeader;
    // Where each section starts and ends in the list, in order.
    final List<(String, int, int)> sections = <(String, int, int)>[];
    if (section != null) {
      int start = 0;
      for (int i = 1; i <= list.length; i++) {
        if (i == list.length || section(list[i]) != section(list[start])) {
          sections.add((section(list[start]), start, i));
          start = i;
        }
      }
    }
    return <Widget>[
      if (header != null) SliverToBoxAdapter(child: header),
      if (section == null)
        SliverList.separated(
          itemCount: list.length,
          itemBuilder: (BuildContext context, int index) => _rowAt(list, index, rows, whole: whole),
          separatorBuilder: (_, _) => _line(tokens),
        )
      else
        for (final (String name, int start, int end) in sections)
          // The heading stays at the top only while its own section is on
          // screen; the next one pushes it away.
          SliverMainAxisGroup(
            slivers: <Widget>[
              PinnedHeaderSliver(child: sectionHeader?.call(name) ?? _SectionHeading(name)),
              SliverList.separated(
                itemCount: end - start,
                itemBuilder: (BuildContext context, int index) => _rowAt(list, start + index, rows, whole: whole),
                separatorBuilder: (_, _) => _line(tokens),
              ),
            ],
          ),
      if (footer != null) SliverToBoxAdapter(child: footer),
    ];
  }

  @override
  Widget asSliver(BuildContext context) {
    final List<T> list = items is List<T> ? items as List<T> : items.toList(growable: false);
    if (list.isEmpty) {
      final Tokens tokens = TokenTheme.of(context);
      final Widget? header = this.header;
      return SliverMainAxisGroup(
        slivers: <Widget>[
          if (header != null) SliverToBoxAdapter(child: header),
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: tokens.size(.lg)),
              child: Center(
                child: _whenEmpty ?? Text(empty ?? FeatherlineStrings.of(context).nothingHere, color: tokens.muted),
              ),
            ),
          ),
        ],
      );
    }
    final Reveal<T>? reveal = this.reveal;
    if (reveal == null) {
      return SliverMainAxisGroup(slivers: _slivers(context, list, null));
    }
    return _PartRevealer<T>(
      reveal: reveal,
      items: list,
      motion: _motion(context),
      builder: (Map<int, BuildContext> rows) => SliverMainAxisGroup(slivers: _slivers(context, list, rows)),
    );
  }
}

/// Calls [onSeen] once, when [child] comes into sight in the scroll it is
/// in, or a little before. With no scroll around it, it is in sight.
class _WhenSeen extends StatefulWidget {
  const _WhenSeen({required this.onSeen, required this.child});

  final VoidCallback onSeen;
  final Widget child;

  @override
  State<_WhenSeen> createState() => _WhenSeenState();
}

class _WhenSeenState extends State<_WhenSeen> {
  ScrollableState? _scroll;
  bool _seen = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The scroll it moves in: not a list's own, which stands still here.
    ScrollableState? scroll = Scrollable.maybeOf(context);
    while (scroll != null && scroll.widget.physics is NeverScrollableScrollPhysics) {
      scroll = Scrollable.maybeOf(scroll.context);
    }
    if (!identical(scroll, _scroll)) {
      _scroll?.position.removeListener(_look);
      _scroll = scroll;
      scroll?.position.addListener(_look);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _look());
  }

  @override
  void dispose() {
    _scroll?.position.removeListener(_look);
    super.dispose();
  }

  void _look() {
    if (_seen || !mounted) {
      return;
    }
    final RenderObject? here = context.findRenderObject();
    final RenderObject? room = _scroll?.context.findRenderObject();
    if (here is! RenderBox || !here.hasSize) {
      return;
    }
    if (room is RenderBox && room.hasSize) {
      final double top = here.localToGlobal(Offset.zero, ancestor: room).dy;
      if (top > room.size.height + 240) {
        return;
      }
    }
    _seen = true;
    // Loading more changes state: not while a frame is being made.
    scheduleMicrotask(widget.onSeen);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Runs [onRefresh] when the scrollable [child] is pulled down past its top
/// and released, showing a spinner until it completes.
class _PullToRefresh extends StatefulWidget {
  const _PullToRefresh({required this.onRefresh, required this.child});

  final Future<void> Function() onRefresh;
  final Widget child;

  @override
  State<_PullToRefresh> createState() => _PullToRefreshState();
}

class _PullToRefreshState extends State<_PullToRefresh> {
  /// How far past the top the list must be pulled, in logical pixels.
  static const double _pullDistance = 72;

  bool _armed = false;
  bool _refreshing = false;

  bool _onScroll(ScrollNotification notification) {
    if (_refreshing || notification.depth != 0) {
      return false;
    }
    if (notification is ScrollUpdateNotification) {
      if (notification.dragDetails != null) {
        // Still under the finger: armed only while pulled far enough.
        _armed = notification.metrics.pixels <= -_pullDistance;
      } else if (_armed) {
        // Released while armed.
        _armed = false;
        _refresh();
      }
    } else if (notification is ScrollEndNotification && _armed) {
      _armed = false;
      _refresh();
    }
    return false;
  }

  void _refreshOnce() {
    if (!_refreshing) {
      _refresh();
    }
  }

  Future<void> _refresh() async {
    setState(() => _refreshing = true);
    try {
      await widget.onRefresh();
    } finally {
      if (mounted) {
        setState(() => _refreshing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final Tokens tokens = TokenTheme.of(context);
    return fl.Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (_refreshing)
          Padding(
            padding: EdgeInsets.symmetric(vertical: tokens.size(.sm)),
            child: const Center(child: Spinner()),
          ),
        Expanded(
          // Pulling is not possible for everyone: a screen reader gets the
          // same as an action, and a keyboard as F5 and Ctrl or Cmd with R.
          child: CallbackShortcuts(
            bindings: <ShortcutActivator, VoidCallback>{
              const SingleActivator(LogicalKeyboardKey.f5): _refreshOnce,
              const SingleActivator(LogicalKeyboardKey.keyR, control: true): _refreshOnce,
              const SingleActivator(LogicalKeyboardKey.keyR, meta: true): _refreshOnce,
            },
            child: Semantics(
              explicitChildNodes: true,
              customSemanticsActions: <CustomSemanticsAction, VoidCallback>{
                CustomSemanticsAction(label: FeatherlineStrings.of(context).refresh): _refreshOnce,
              },
              child: NotificationListener<ScrollNotification>(onNotification: _onScroll, child: widget.child),
            ),
          ),
        ),
      ],
    );
  }
}

class _PagedList<T, C> extends StatelessWidget implements Fills, ScrollPart {
  const _PagedList(this.source, this.item, this.empty, this.header, this.where, this.section, this.sectionHeader);

  final String Function(T item)? section;
  final Widget Function(String name)? sectionHeader;

  final Paged<T, C> source;
  final Widget Function(T item) item;
  final String? empty;
  final Widget? header;
  final bool Function(T item)? where;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (BuildContext context, BoxConstraints given) =>
        Watch(() => _show(context, part: false, tall: given.hasBoundedHeight)),
  );

  @override
  Widget asSliver(BuildContext context) => Watch(() => _show(context, part: true));

  /// What the list shows now. As a [part] of a larger scroll, each state is
  /// a part of that scroll; on its own, it fills the space it has, or is as
  /// tall as what it shows where there is no height to fill ([tall]).
  Widget _show(BuildContext context, {required bool part, bool tall = true}) {
    final FeatherlineStrings strings = FeatherlineStrings.of(context);
    final Tokens tokens = TokenTheme.of(context);
    Widget state(String name, Widget child) => part
        ? SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: tokens.size(.lg)),
              child: child,
            ),
          )
        : _fadeBetween(
            context,
            name,
            tall
                ? child
                : Padding(
                    padding: EdgeInsets.symmetric(vertical: tokens.size(.lg)),
                    child: child,
                  ),
            tall: tall,
          );

    final Async<List<T>> current = source();
    if (!current.hasData) {
      final Widget waiting = switch (current) {
        Failed<List<T>>(error: final Object problem) => Message(
          strings.somethingWentWrong,
          detail: '$problem',
          action: strings.tryAgain,
          onAction: () {
            source.reload();
          },
        ),
        _ => const Center(child: Spinner()),
      };
      final String name = current is Failed<List<T>> ? 'failed' : 'loading';
      // What is above the list does not wait for the list: the header
      // stays, with the spinner or the failure where the rows will be.
      if (header != null && !part) {
        return _fadeBetween(
          context,
          'header, $name',
          ListOf<T>._paged(const <Never>[], item, header: header, whenEmpty: waiting),
          tall: tall,
        );
      }
      return state(name, waiting);
    }
    // Starting over with nothing to show yet, as after a change of filter:
    // nothing has been found out, so it is loading, not empty.
    if (current is Loading<List<T>> && current.data!.isEmpty && header == null) {
      return state('loading', const Center(child: Spinner()));
    }
    final bool moreFailed = source.moreError != null;
    final Widget? footer = moreFailed
        ? Padding(
            padding: EdgeInsets.symmetric(vertical: tokens.size(.md)),
            child: fl.Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(strings.couldNotLoadMore, kind: .caption),
                SizedBox(height: tokens.size(.sm)),
                Button(
                  strings.tryAgain,
                  kind: .secondary,
                  onTap: () {
                    source.loadMore();
                  },
                ),
              ],
            ),
          )
        : source.isLoadingMore
        ? Padding(
            padding: EdgeInsets.symmetric(vertical: tokens.size(.md)),
            child: const Center(child: Spinner()),
          )
        : null;
    final bool Function(T item)? where = this.where;
    final List<T> shown = where == null ? current.data! : current.data!.where(where).toList(growable: false);
    // Nothing loaded so far passes the filter, and there are pages left: it
    // is not known to be empty. With no rows there is no end to scroll to,
    // so the list goes on by itself for a few pages and then offers to.
    final bool searchingOn = where != null && shown.isEmpty && source.hasMore;
    final ListOf<T> list = ListOf<T>._paged(
      shown,
      item,
      whenEmpty: searchingOn ? _SearchOn<T, C>(source, failed: moreFailed) : null,
      empty: empty,
      header: header,
      // Inside a larger scroll, that scroll is what gets pulled.
      onRefresh: part ? null : source.reload,
      reveal: source.revealing,
      section: section,
      sectionHeader: sectionHeader,
      // After a failure the user retries with the button; scrolling does
      // not hammer a failing request.
      onEndReached: () {
        if (source.hasMore && source.moreError == null) {
          source.loadMore();
        }
      },
      footer: footer,
    );
    return part ? list.asSliver(context) : _fadeBetween(context, 'data', list, tall: tall);
  }
}

/// Shown in place of a filtered list's rows when nothing loaded so far
/// passes the filter and there are pages left: loads a few more by itself,
/// then offers to go on.
class _SearchOn<T, C> extends StatefulWidget {
  const _SearchOn(this.source, {required this.failed});

  final Paged<T, C> source;

  /// Whether the last page asked for failed to load.
  final bool failed;

  @override
  State<_SearchOn<T, C>> createState() => _SearchOnState<T, C>();
}

class _SearchOnState<T, C> extends State<_SearchOn<T, C>> {
  /// How many pages are loaded without asking, each time.
  static const int _atOnce = 3;

  int _left = _atOnce;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    // Not during the build this was made in: loading changes state.
    scheduleMicrotask(_go);
  }

  void _go() {
    if (!mounted || _busy || _left == 0) {
      return;
    }
    _left -= 1;
    _busy = true;
    widget.source.loadMore().whenComplete(() {
      if (!mounted) {
        // Something passed the filter, or the pages ran out.
        return;
      }
      setState(() => _busy = false);
      if (widget.source.moreError == null) {
        _go();
      }
    });
  }

  void _again() {
    setState(() => _left = _atOnce);
    _go();
  }

  @override
  Widget build(BuildContext context) {
    final FeatherlineStrings strings = FeatherlineStrings.of(context);
    final Tokens tokens = TokenTheme.of(context);
    if (!widget.failed && (_busy || _left > 0)) {
      return const Spinner();
    }
    return fl.Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(widget.failed ? strings.couldNotLoadMore : strings.nothingFoundSoFar, kind: .caption),
        SizedBox(height: tokens.size(.sm)),
        Button(
          widget.failed ? strings.tryAgain : strings.searchFurther,
          kind: .secondary,
          onTap: _busy ? null : _again,
        ),
      ],
    );
  }
}

/// Shows a page-by-page list on screen.
extension PagedList<T, C> on Paged<T, C> {
  /// A scrolling list that loads the next page as its end comes into view,
  /// refreshes when pulled down, and shows loading and error states for the
  /// first page and for further pages. Takes up the remaining space of its
  /// [Page] or [Column].
  ///
  /// ```dart
  /// feed.list((post) => Tile(post.title))
  /// ```
  ///
  /// [section] names the section of each item, for headings that stay at
  /// the top while their section scrolls; see [ListOf.section].
  ///
  /// [where] shows only the loaded items it accepts; it is tracked, so the
  /// list follows a filter kept in state. When none of them passes and
  /// there are pages left, the list loads a few more by itself, and then
  /// says that nothing was found so far and offers to search further.
  /// [header] is shown above the first item and scrolls with the list. It
  /// is there while the list loads and when it has failed, with the
  /// spinner or the failure below it.
  Widget list(
    Widget Function(T item) item, {
    String? empty,
    Widget? header,
    bool Function(T item)? where,
    String Function(T item)? section,
    Widget Function(String name)? sectionHeader,
  }) => _PagedList<T, C>(this, item, empty, header, where, section, sectionHeader);
}

/// Shows a different layout depending on how much width there is.
///
/// ```dart
/// Adaptive(
///   compact: () => Column([summary, details]),
///   expanded: () => Row([Expanded(child: summary), Expanded(child: details)]),
/// )
/// ```
///
/// The width measured is the space this widget is given, not the screen, so
/// it also works inside a pane or a preview frame. A size without a layout
/// uses the next smaller one.
class Adaptive extends StatelessWidget {
  /// Content chosen by the width available.
  const Adaptive({super.key, required this.compact, this.medium, this.expanded});

  /// The layout for a phone-width space. Also used for wider spaces that
  /// have no layout of their own.
  final Widget Function() compact;

  /// The layout from 600 logical pixels wide.
  final Widget Function()? medium;

  /// The layout from 840 logical pixels wide.
  final Widget Function()? expanded;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final Widget Function() layout = switch (TokenTheme.of(context).sizeClass(constraints.maxWidth)) {
          .compact => compact,
          .medium => medium ?? compact,
          .expanded => expanded ?? medium ?? compact,
        };
        return layout();
      },
    );
  }
}

/// Children in as many equal columns as fit, wrapping onto further rows.
/// One column on a phone, more on wider screens, with no breakpoints to
/// write.
class Grid extends StatelessWidget {
  /// Children in as many columns as fit, each at least [minItemWidth] wide.
  const Grid(this.children, {super.key, this.minItemWidth = 160, this.gap = Gap.md, this.fill = false});

  /// What is laid out, row by row.
  final List<Widget> children;

  /// The narrowest a column may be. Columns are added while each stays at
  /// least this wide.
  final double minItemWidth;

  /// Spacing between columns and between rows.
  final Gap gap;

  /// Whether a few children share the whole width: where there is room for
  /// more columns than there are children, there are only as many columns
  /// as children. Two things side by side on a wide screen and one over
  /// the other on a phone are `Grid([a, b], minItemWidth: 300, fill: true)`.
  final bool fill;

  @override
  Widget build(BuildContext context) {
    final double spacing = TokenTheme.of(context).size(gap);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width = constraints.maxWidth;
        final int fit = math.max(1, ((width + spacing) / (minItemWidth + spacing)).floor());
        final int columns = fill && children.isNotEmpty ? math.min(fit, children.length) : fit;
        // Rounded down a hair so that rounding never pushes the last column
        // of a row onto the next one.
        final double itemWidth = ((width - spacing * (columns - 1)) / columns) - 0.01;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: <Widget>[for (final Widget child in children) SizedBox(width: itemWidth, child: child)],
        );
      },
    );
  }
}

/// The arrow at the start of a page's header that returns to the screen
/// before. [Page] shows it by itself whenever there is one to return to.
class BackButton extends StatelessWidget {
  /// The Back arrow.
  const BackButton({super.key});

  @override
  Widget build(BuildContext context) {
    final Tokens tokens = TokenTheme.of(context);
    return Pressable(
      label: FeatherlineStrings.of(context).back,
      onTap: () => Navigator.of(context).maybePop(),
      builder: (BuildContext context, Press press) => DecoratedBox(
        decoration: BoxDecoration(shape: BoxShape.circle, border: tokens.focusRing(press.focused)),
        child: SizedBox.square(
          dimension: _minTarget,
          // Starts at the page's edge, like the text under it.
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Mark(MarkKind.back, size: 22, color: tokens.text),
          ),
        ),
      ),
    );
  }
}

/// The frame of a screen: a title, a back button when there is somewhere to
/// go back to, optional actions, and the content.
///
/// ```dart
/// Page(title: 'Todos', [
///   Input(query, label: 'Search'),
///   todos.view((items) => ListOf(items, (t) => Tile(t.title))),
/// ])
/// ```
class Page extends StatelessWidget {
  /// The frame of a screen: a [title], optional [actions], and [children].
  const Page(
    this.children, {
    super.key,
    required this.title,
    this.actions = const <Widget>[],
    this.gap = Gap.md,
    this.fullWidth = false,
  });

  /// The content, from top to bottom.
  final List<Widget> children;

  /// Shown at the top of the screen, and said by screen readers on arrival.
  final String title;

  /// Whether the content may use the whole width of a wide screen. By
  /// default it is kept to the tokens' content width and centred. Set this
  /// for pages that need the room, such as tables or galleries.
  final bool fullWidth;

  /// Widgets shown beside the title, typically one or two [Button]s.
  final List<Widget> actions;

  /// Spacing between the children.
  final Gap gap;

  @override
  Widget build(BuildContext context) {
    final Tokens tokens = TokenTheme.of(context);
    final bool canGoBack = ModalRoute.of(context)?.canPop ?? false;
    final bool fills = children.any(_fills);
    final Style? look = tokens.styles.page;
    final double side = tokens.size(look?.padX ?? Gap.md);
    return ColoredBox(
      color: look?.fill?.of(tokens) ?? tokens.background,
      child: SafeArea(
        // On a wide screen the content keeps a readable width and is centred.
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: fullWidth ? double.infinity : tokens.contentWidth),
            child: Padding(
              // The bottom inset keeps content above the on-screen keyboard.
              padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
              // What is on the page but not in its scroll (an action, a bar
              // above a list) can follow how far the page has scrolled.
              child: ScreenScroll(
                child: fl.Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    SizedBox(height: tokens.size(.sm)),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: side),
                      child: fl.Row(
                        children: <Widget>[
                          if (canGoBack) ...<Widget>[const BackButton(), SizedBox(width: tokens.size(.xs))],
                          Expanded(
                            child: Semantics(header: true, child: Text(title, kind: .title, maxLines: 2)),
                          ),
                          for (final Widget action in actions) ...<Widget>[SizedBox(width: tokens.size(.sm)), action],
                        ],
                      ),
                    ),
                    SizedBox(height: tokens.size(.md)),
                    Expanded(
                      // A page scrolls. With a list in it, the list fills
                      // the room that is left and is what scrolls, while
                      // there is room for it: see [_RenderColumn.room].
                      child: LayoutBuilder(
                        builder: (BuildContext context, BoxConstraints given) => SingleChildScrollView(
                          // With a list, the list is the screen's own scroll.
                          primary: fills ? false : null,
                          // The margins at the sides are part of what scrolls,
                          // so a shadow or a highlight that reaches into them
                          // is not cut off, and a drag there scrolls.
                          padding: EdgeInsets.symmetric(horizontal: side),
                          child: _ColumnFlex(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            mainAxisSize: fills ? MainAxisSize.max : MainAxisSize.min,
                            spacing: tokens.size(gap),
                            room: fills ? given.maxHeight : null,
                            foot: tokens.size(.lg),
                            children: _layOut(children, Axis.vertical),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ResourceView<T> extends StatelessWidget implements Fills {
  const _ResourceView(this.source, this.builder, this.loading, this.error);

  final Resource<T> source;
  final Widget Function(T data) builder;
  final Widget? loading;
  final Widget Function(Object error)? error;

  @override
  Widget build(BuildContext context) {
    final FeatherlineStrings strings = FeatherlineStrings.of(context);
    // Where there is a height to fill, the view fills it. Inside something
    // that scrolls there is none: the view is then as tall as what it
    // shows, and what it says while waiting or failing does not scroll.
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints given) {
        final bool tall = given.hasBoundedHeight;
        return Watch(() {
          final Async<T> current = source();
          if (current.hasData) {
            final Widget child = builder(current.data as T);
            return _fadeBetween(
              context,
              'data',
              _fills(child) ? child : Align(alignment: AlignmentDirectional.topStart, child: child),
              tall: tall,
            );
          }
          if (current case Failed<T>(error: final Object problem)) {
            void again() {
              source.reload();
            }

            return _fadeBetween(
              context,
              'failed',
              error?.call(problem) ??
                  (tall
                      ? Message(
                          strings.somethingWentWrong,
                          detail: '$problem',
                          action: strings.tryAgain,
                          onAction: again,
                        )
                      : Column(gap: Gap.md, align: CrossAxisAlignment.center, [
                          Text(strings.somethingWentWrong, kind: TextKind.heading, align: TextAlign.center),
                          Text('$problem', kind: TextKind.caption, align: TextAlign.center),
                          Button(strings.tryAgain, onTap: again, kind: ButtonKind.secondary),
                        ])),
              tall: tall,
            );
          }
          return _fadeBetween(context, 'loading', loading ?? const Center(child: Spinner()), tall: tall);
        });
      },
    );
  }
}

/// Shows a resource on screen.
extension ResourceView<T> on Resource<T> {
  /// Builds [builder] with the data once there is some, and shows a spinner
  /// or an error with a retry button otherwise. A refresh keeps the old
  /// data visible. Takes up the remaining space of its [Page] or [Column].
  ///
  /// A page with a view in it does not scroll: the view has the room that
  /// is left. For a view that is one part of a long page, wrap it:
  /// `Styled(child: kites.view(...))` is as tall as what it shows, and the
  /// page scrolls.
  Widget view(Widget Function(T data) builder, {Widget? loading, Widget Function(Object error)? error}) =>
      _ResourceView<T>(this, builder, loading, error);
}

/// Scrolls a list to an item, or to its end, when its [reveal] is asked.
class _Revealer<T> extends StatefulWidget {
  const _Revealer({required this.reveal, required this.items, required this.motion, required this.builder});

  final Reveal<T> reveal;
  final List<T> items;
  final Duration motion;
  final Widget Function(ScrollController controller, Map<int, BuildContext> rows) builder;

  @override
  State<_Revealer<T>> createState() => _RevealerState<T>();
}

class _RevealerState<T> extends State<_Revealer<T>> {
  final ScrollController _controller = ScrollController();

  /// The rows that are built now, by their place in the list.
  final Map<int, BuildContext> _rows = <int, BuildContext>{};

  Effect? _watch;
  int _answered = 0;

  @override
  void initState() {
    super.initState();
    // A request made before the list was on screen is not answered: it was
    // for whatever showed the list then.
    _answered = widget.reveal.request?.id ?? 0;
    _listen();
  }

  @override
  void didUpdateWidget(_Revealer<T> old) {
    super.didUpdateWidget(old);
    if (!identical(old.reveal, widget.reveal)) {
      _answered = widget.reveal.request?.id ?? 0;
      _listen();
    }
  }

  void _listen() {
    _watch?.dispose();
    _watch = effect(() {
      final RevealRequest<T>? asked = widget.reveal.request;
      if (asked == null || asked.id <= _answered) {
        return;
      }
      _answered = asked.id;
      // After the frame, so that an item added together with the request
      // is already in the list.
      WidgetsBinding.instance.addPostFrameCallback((_) => asked.end ? _toEnd(3) : _toItem(asked.item as T));
      WidgetsBinding.instance.scheduleFrame();
    });
  }

  Future<void> _toEnd(int tries) => _scrollToEnd(() => mounted, _controller, widget.motion, tries);

  Future<void> _toItem(T item) =>
      _scrollToRow(() => mounted, _controller, _rows, () => widget.items.indexOf(item), widget.motion);

  @override
  void dispose() {
    _watch?.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(_controller, _rows);
}

/// Tells its list where the row at [index] is, for as long as it is built.
class _RowPlace extends StatefulWidget {
  const _RowPlace({required this.index, required this.rows, required this.child});

  final int index;
  final Map<int, BuildContext> rows;
  final Widget child;

  @override
  State<_RowPlace> createState() => _RowPlaceState();
}

class _RowPlaceState extends State<_RowPlace> {
  @override
  void initState() {
    super.initState();
    widget.rows[widget.index] = context;
  }

  @override
  void didUpdateWidget(_RowPlace old) {
    super.didUpdateWidget(old);
    if (old.index != widget.index) {
      if (identical(old.rows[old.index], context)) {
        old.rows.remove(old.index);
      }
      widget.rows[widget.index] = context;
    }
  }

  @override
  void dispose() {
    if (identical(widget.rows[widget.index], context)) {
      widget.rows.remove(widget.index);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// The built-in heading of a list's section: its name on the page's
/// background, so the rows scrolling under it do not show through.
class _SectionHeading extends StatelessWidget {
  const _SectionHeading(this.name);

  final String name;

  @override
  Widget build(BuildContext context) {
    final Tokens tokens = TokenTheme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.background,
        border: Border(bottom: BorderSide(color: tokens.border)),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: tokens.size(.sm)),
        child: Semantics(
          header: true,
          child: fl.Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: tokens.textStyle(.caption).copyWith(fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }
}

/// Different kinds of content that scroll together as one: a carousel, a
/// heading, a grid and a list, say. Takes up the remaining space of its
/// [Page], like a list.
///
/// ```dart
/// Page(title: 'Home', [
///   Scroll([
///     Pager(offers, offerView, label: 'Offers', height: 160),
///     Text('Recent', kind: .heading),
///     orders.list(orderRow),
///   ]),
/// ])
/// ```
///
/// A list inside it still builds its rows only as they come into view,
/// keeps its sections, and loads its next page near the end. [onRefresh]
/// runs when the whole scroll is pulled down.
class Scroll extends StatefulWidget implements Fills {
  /// One scroll holding [children] of any kind.
  const Scroll(this.children, {super.key, this.gap = Gap.md, this.onRefresh, this.center = false, this.fit = false})
    : assert(
        !(center || fit) || onRefresh == null,
        'A scroll that is centred or fits has nothing to pull: leave out onRefresh.',
      );

  /// What scrolls, from top to bottom.
  final List<Widget> children;

  /// The space between the children.
  final Gap gap;

  /// When set, pulling down past the top runs this, and a spinner shows
  /// until it completes.
  final Future<void> Function()? onRefresh;

  /// Whether the children sit in the middle of the room when they are
  /// shorter than it, and scroll only when they are taller: for a few
  /// words on an empty screen, not for a list.
  final bool center;

  /// Whether it is only as tall as what it holds where there is room, and
  /// scrolls where there is not: a list inside a panel. Its children fill
  /// its width.
  final bool fit;

  @override
  State<Scroll> createState() => _ScrollState();
}

class _ScrollState extends State<Scroll> {
  final ScrollController _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Tokens tokens = TokenTheme.of(context);
    final double space = tokens.size(widget.gap);
    final List<Widget> children = widget.children;
    final Future<void> Function()? onRefresh = widget.onRefresh;
    if (widget.fit) {
      return SingleChildScrollView(
        controller: _controller,
        child: fl.Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (int i = 0; i < children.length; i++) ...<Widget>[
              if (i > 0 && space > 0) SizedBox(height: space),
              children[i],
            ],
          ],
        ),
      );
    }
    if (widget.center) {
      // As tall as what it holds, in the middle; it scrolls once that is
      // more than the room.
      return Center(
        child: SingleChildScrollView(
          controller: _controller,
          child: fl.Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              for (int i = 0; i < children.length; i++) ...<Widget>[if (i > 0) SizedBox(height: space), children[i]],
            ],
          ),
        ),
      );
    }
    final Widget scroller = _ScrollHost(
      controller: _controller,
      child: LayoutBuilder(
        // Built under the host, so the lists inside can find the scroll.
        // Where there is no height to fill, as in a card on a page that
        // scrolls, it is as tall as what it holds and scrolls with that.
        builder: (BuildContext context, BoxConstraints given) => CustomScrollView(
          controller: _controller,
          shrinkWrap: !given.hasBoundedHeight,
          physics: !given.hasBoundedHeight
              ? const NeverScrollableScrollPhysics()
              : onRefresh == null
              ? null
              : const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          slivers: <Widget>[
            for (int i = 0; i < children.length; i++) ...<Widget>[
              if (i > 0) SliverToBoxAdapter(child: SizedBox(height: space)),
              if (children[i] case final ScrollPart part)
                part.asSliver(context)
              else
                SliverToBoxAdapter(child: children[i]),
            ],
            if (given.hasBoundedHeight) SliverPadding(padding: EdgeInsets.only(bottom: tokens.size(.lg))),
          ],
        ),
      ),
    );
    return onRefresh == null ? scroller : _PullToRefresh(onRefresh: onRefresh, child: scroller);
  }
}

/// A list builds its rows as they come into view, so its length is a guess
/// until the end is on screen: go, then look again.
Future<void> _scrollToEnd(bool Function() alive, ScrollController controller, Duration motion, int tries) async {
  if (!alive() || !controller.hasClients || tries == 0) {
    return;
  }
  final double end = controller.position.maxScrollExtent;
  if (motion == Duration.zero) {
    controller.jumpTo(end);
  } else {
    await controller.animateTo(end, duration: motion, curve: Curves.easeOut);
  }
  if (alive() && controller.hasClients && controller.position.maxScrollExtent > end + 1) {
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToEnd(alive, controller, motion, tries - 1));
  }
}

/// Rows that are far away are not built, so nobody knows where they are.
/// Jump towards the row by a guess from the rows that are built, look
/// again, and once the row exists, bring it into view.
///
/// [rows] are the rows built now, by their place in the list; [indexOf]
/// says where the wanted row is, or a negative number when it has gone.
Future<void> _scrollToRow(
  bool Function() alive,
  ScrollController controller,
  Map<int, BuildContext> rows,
  int Function() indexOf,
  Duration motion, {
  RenderObject? Function()? listItself,
}) async {
  bool wrapped = false;
  bool wentToList = false;
  for (int tries = 0; tries < 60; tries++) {
    if (!alive() || !controller.hasClients) {
      return;
    }
    final int index = indexOf();
    if (index < 0) {
      return;
    }
    final BuildContext? row = rows[index];
    if (row != null && row.mounted) {
      await Scrollable.ensureVisible(row, alignment: 0.15, duration: motion, curve: Curves.easeOut);
      return;
    }
    final ScrollPosition position = controller.position;
    final double step;
    if (rows.isEmpty) {
      // None of this list is on screen: it is somewhere else in a larger
      // scroll. Go to where the list itself starts.
      final RenderObject? list = listItself?.call();
      if (list != null && list.attached && !wentToList) {
        wentToList = true;
        try {
          final double start = RenderAbstractViewport.of(list).getOffsetToReveal(list, 0).offset;
          controller.jumpTo(start.clamp(position.minScrollExtent, position.maxScrollExtent));
          await WidgetsBinding.instance.endOfFrame;
          continue;
        } on Object {
          // Not laid out yet: look for it step by step instead.
        }
      }
      // Otherwise look further down, and from the top once the end is
      // reached.
      if (position.pixels >= position.maxScrollExtent - 1) {
        if (wrapped) {
          return;
        }
        wrapped = true;
        controller.jumpTo(position.minScrollExtent);
        await WidgetsBinding.instance.endOfFrame;
        continue;
      }
      step = position.viewportDimension * 0.9;
    } else {
      // Measure from the rows that exist: where the nearest one really is,
      // and how tall rows are on average. A list keeps a row or two built
      // even when it is off screen, so "how many fit the screen" would be a
      // poor guess.
      final int first = rows.keys.reduce(math.min);
      final int last = rows.keys.reduce(math.max);
      final (double, double)? top = _placeOf(rows[first]!);
      final (double, double)? bottom = _placeOf(rows[last]!);
      if (top == null || bottom == null) {
        return;
      }
      final double each = last > first ? math.max(8, (bottom.$1 - top.$1) / (last - first)) : math.max(8, top.$2);
      final double wanted = index > last ? bottom.$1 + (index - last) * each : top.$1 - (first - index) * each;
      step = wanted - position.pixels;
    }
    final double target = (position.pixels + step).clamp(position.minScrollExtent, position.maxScrollExtent);
    if ((target - position.pixels).abs() < 1) {
      return;
    }
    controller.jumpTo(target);
    await WidgetsBinding.instance.endOfFrame;
  }
}

/// Where a built row starts in its scroll, and how tall it is. Null when it
/// cannot be measured now.
(double, double)? _placeOf(BuildContext row) {
  if (!row.mounted) {
    return null;
  }
  final RenderObject? box = row.findRenderObject();
  if (box is! RenderBox || !box.attached || !box.hasSize) {
    return null;
  }
  return (RenderAbstractViewport.of(box).getOffsetToReveal(box, 0).offset, box.size.height);
}

/// Lets the lists inside a [Scroll] reach the scroll they are part of.
class _ScrollHost extends InheritedWidget {
  const _ScrollHost({required this.controller, required super.child});

  final ScrollController controller;

  static ScrollController? of(BuildContext context) => context.getInheritedWidgetOfExactType<_ScrollHost>()?.controller;

  @override
  bool updateShouldNotify(_ScrollHost old) => old.controller != controller;
}

/// A list that is part of a larger scroll and answers its [reveal].
class _PartRevealer<T> extends StatefulWidget {
  const _PartRevealer({required this.reveal, required this.items, required this.motion, required this.builder});

  final Reveal<T> reveal;
  final List<T> items;
  final Duration motion;
  final Widget Function(Map<int, BuildContext> rows) builder;

  @override
  State<_PartRevealer<T>> createState() => _PartRevealerState<T>();
}

class _PartRevealerState<T> extends State<_PartRevealer<T>> {
  final Map<int, BuildContext> _rows = <int, BuildContext>{};
  Effect? _watch;
  int _answered = 0;

  @override
  void initState() {
    super.initState();
    _answered = widget.reveal.request?.id ?? 0;
    _listen();
  }

  @override
  void didUpdateWidget(_PartRevealer<T> old) {
    super.didUpdateWidget(old);
    if (!identical(old.reveal, widget.reveal)) {
      _answered = widget.reveal.request?.id ?? 0;
      _listen();
    }
  }

  void _listen() {
    _watch?.dispose();
    _watch = effect(() {
      final RevealRequest<T>? asked = widget.reveal.request;
      if (asked == null || asked.id <= _answered) {
        return;
      }
      _answered = asked.id;
      WidgetsBinding.instance.addPostFrameCallback((_) => _answer(asked));
      WidgetsBinding.instance.scheduleFrame();
    });
  }

  Future<void> _answer(RevealRequest<T> asked) async {
    final ScrollController? controller = mounted ? _ScrollHost.of(context) : null;
    if (controller == null) {
      return;
    }
    // The end of this list, which is not the end of the scroll when
    // something follows it.
    final int Function() index = asked.end
        ? () => widget.items.length - 1
        : () => widget.items.indexOf(asked.item as T);
    await _scrollToRow(
      () => mounted,
      controller,
      _rows,
      index,
      widget.motion,
      listItself: () => mounted ? context.findRenderObject() : null,
    );
  }

  @override
  void dispose() {
    _watch?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(_rows);
}
