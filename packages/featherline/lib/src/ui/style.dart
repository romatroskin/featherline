import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/widgets.dart';

import 'tokens.dart';

/// A colour for a [Style]: one of the app's own, or an exact one.
///
/// ```dart
/// Style(fill: .primary, ink: .onPrimary)                 // follows the theme
/// Style(fill: Tint.color(Color(0xFFFFE08A)))             // always this colour
/// ```
///
/// Prefer the app's own colours. They follow light and dark mode, and the
/// check tool knows which pairs have enough contrast.
class Tint {
  /// Exactly this colour, in every theme.
  const Tint.color(Color color) : _color = color, _dark = null, _role = null;

  /// A colour of the app's own that follows light and dark: [light] where
  /// the theme's background is light, [dark] where it is dark.
  ///
  /// ```dart
  /// const Tint accent = Tint.pair(Color(0xFF7A3EF0), Color(0xFFC9B2FF));
  /// Box([...], style: Style(fill: accent))
  /// ```
  const Tint.pair(Color light, Color dark) : _color = light, _dark = dark, _role = null;

  const Tint._(int role) : _color = null, _dark = null, _role = role;

  final Color? _color;
  final Color? _dark;
  final int? _role;

  /// No colour: nothing is drawn.
  static const Tint none = Tint._(0);

  /// The colour behind everything.
  static const Tint background = Tint._(1);

  /// The colour of boxes, inputs and other raised surfaces.
  static const Tint surface = Tint._(2);

  /// The app's main colour.
  static const Tint primary = Tint._(3);

  /// The colour of text and icons on [primary].
  static const Tint onPrimary = Tint._(4);

  /// The colour of text.
  static const Tint text = Tint._(5);

  /// The colour of captions, hints and other secondary text.
  static const Tint muted = Tint._(6);

  /// The colour of errors and destructive actions.
  static const Tint danger = Tint._(7);

  /// The colour of outlines and dividers.
  static const Tint border = Tint._(8);

  /// The colour of something that went well.
  static const Tint success = Tint._(9);

  /// The colour of something that needs care.
  static const Tint warning = Tint._(10);

  /// The colour of the words around: the ink of the style a thing sits in,
  /// or the theme's text colour where no style gives one. For a mark drawn
  /// in the colour of the text beside it.
  static const Tint ink = Tint._(11);

  /// The colour under [tokens], or null for [none].
  Color? of(Tokens tokens) =>
      (_dark != null && tokens.isDark ? _dark : _color) ??
      switch (_role) {
        1 => tokens.background,
        2 => tokens.surface,
        3 => tokens.primary,
        4 => tokens.onPrimary,
        5 => tokens.text,
        6 => tokens.muted,
        7 => tokens.danger,
        8 => tokens.border,
        9 => tokens.success,
        10 => tokens.warning,
        // A style gives its ink by making it the text colour below it.
        11 => tokens.text,
        _ => null,
      };
}

/// What is going on with a component right now. `Pressable` reports it, and
/// a [Style] picks its look from it.
class Press {
  /// How a control answers a press.
  const Press({
    this.pressed = false,
    this.focused = false,
    this.hovered = false,
    this.enabled = true,
    this.selected = false,
    this.invalid = false,
  });

  /// A finger or the mouse button is down on it.
  final bool pressed;

  /// It has keyboard focus.
  final bool focused;

  /// The mouse pointer is over it.
  final bool hovered;

  /// It can be used.
  final bool enabled;

  /// It is the chosen one of several.
  final bool selected;

  /// What it holds is not acceptable.
  final bool invalid;

  /// The same, with some values replaced.
  Press copyWith({bool? selected, bool? invalid, bool? enabled}) => Press(
    pressed: pressed,
    focused: focused,
    hovered: hovered,
    enabled: enabled ?? this.enabled,
    selected: selected ?? this.selected,
    invalid: invalid ?? this.invalid,
  );
}

/// A measure for each side, in logical pixels: padding that is not the
/// same all round, or a border on some sides only.
///
/// ```dart
/// Style(pad: Edges(left: 12, top: 6, right: 12, bottom: 10))
/// Style(pad: Edges.symmetric(x: 20, y: 6))
/// Style(border: .border, borderEdges: Edges(top: 1, bottom: 1))
/// ```
///
/// A side left out is 0.
class Edges {
  /// Each side's measure.
  const Edges({this.left = 0, this.top = 0, this.right = 0, this.bottom = 0});

  /// The same on every side.
  const Edges.all(double value) : this(left: value, top: value, right: value, bottom: value);

  /// [x] on the left and right, [y] on the top and bottom.
  const Edges.symmetric({double x = 0, double y = 0}) : this(left: x, top: y, right: x, bottom: y);

  /// The left side's measure.
  final double left;

  /// The top side's measure.
  final double top;

  /// The right side's measure.
  final double right;

  /// The bottom side's measure.
  final double bottom;

  /// These as Flutter's own kind.
  EdgeInsets get insets => EdgeInsets.fromLTRB(left, top, right, bottom);

  @override
  bool operator ==(Object other) =>
      other is Edges && other.left == left && other.top == top && other.right == right && other.bottom == bottom;

  @override
  int get hashCode => Object.hash(left, top, right, bottom);
}

/// How round each corner is, where they are not all the same: a sheet
/// round only at the top, a speech bubble with one sharp corner.
///
/// ```dart
/// Style(corners: Corners.top(20))
/// Style(corners: Corners(topLeft: 16, topRight: 16, bottomRight: 16))
/// ```
///
/// A corner left out is square.
class Corners {
  /// Each corner's radius in logical pixels.
  const Corners({this.topLeft = 0, this.topRight = 0, this.bottomRight = 0, this.bottomLeft = 0});

  /// Round at the top, square at the bottom.
  const Corners.top(double radius) : this(topLeft: radius, topRight: radius);

  /// Round at the bottom, square at the top.
  const Corners.bottom(double radius) : this(bottomLeft: radius, bottomRight: radius);

  /// Round on the left, square on the right.
  const Corners.left(double radius) : this(topLeft: radius, bottomLeft: radius);

  /// Round on the right, square on the left.
  const Corners.right(double radius) : this(topRight: radius, bottomRight: radius);

  /// The top left corner's radius.
  final double topLeft;

  /// The top right corner's radius.
  final double topRight;

  /// The bottom right corner's radius.
  final double bottomRight;

  /// The bottom left corner's radius.
  final double bottomLeft;

  /// These corners as Flutter's own kind.
  BorderRadius get borderRadius => BorderRadius.only(
    topLeft: Radius.circular(topLeft),
    topRight: Radius.circular(topRight),
    bottomRight: Radius.circular(bottomRight),
    bottomLeft: Radius.circular(bottomLeft),
  );

  @override
  bool operator ==(Object other) =>
      other is Corners &&
      other.topLeft == topLeft &&
      other.topRight == topRight &&
      other.bottomRight == bottomRight &&
      other.bottomLeft == bottomLeft;

  @override
  int get hashCode => Object.hash(topLeft, topRight, bottomRight, bottomLeft);
}

/// One shadow of a box, in a stylesheet's own measures: how soft it is,
/// where it falls, how far it reaches, and whether it falls inside.
///
/// ```dart
/// Shade(24, y: 12)                    // soft, and below
/// Shade(0, spread: 3, tint: .primary) // a ring
/// Shade(4, y: 2, inner: true)         // pressed in
/// ```
class Shade {
  /// A shadow softened over [blur] logical pixels.
  const Shade(this.blur, {this.x = 0, this.y = 0, this.spread = 0, this.tint, this.inner = false});

  /// How soft its edge is, in logical pixels. Zero is a hard edge.
  final double blur;

  /// How far right it falls.
  final double x;

  /// How far down it falls.
  final double y;

  /// How much larger than the box it is, or with [inner] how far in it
  /// reaches.
  final double spread;

  /// Its colour, instead of a soft black.
  final Tint? tint;

  /// Whether it falls inside the box, as on something pressed in.
  final bool inner;

  @override
  bool operator ==(Object other) =>
      other is Shade &&
      other.blur == blur &&
      other.x == x &&
      other.y == y &&
      other.spread == spread &&
      other.tint == tint &&
      other.inner == inner;

  @override
  int get hashCode => Object.hash(blur, x, y, spread, tint, inner);
}

/// How a box looks: its colours, outline, shape, spacing and shadow, and how
/// those change while it is hovered, pressed, focused, selected, invalid or
/// disabled.
///
/// ```dart
/// const pill = Style(
///   fill: .primary,
///   ink: .onPrimary,
///   radius: 999,
///   padX: .lg,
///   shadow: 4,
///   hovered: Style(shadow: 8),
///   pressed: Style(shadow: 0, opacity: 0.9),
/// );
/// ```
///
/// Every value is optional. A style says only what it changes, so styles
/// layer: a component's own look, then the app's, then one instance's.
class Style {
  /// A look. Every part is optional; a part left out keeps what it was.
  const Style({
    this.fill,
    this.gradient,
    this.gradientAngle,
    this.gradientStops,
    this.gradientRound,
    this.ink,
    this.border,
    this.borderWidth,
    this.borderEdges,
    this.underline,
    this.radius,
    this.corners,
    this.clip,
    this.blur,
    this.rotate,
    this.scale,
    this.moveX,
    this.moveY,
    this.shiftX,
    this.shiftY,
    this.hug,
    this.bleed,
    this.padX,
    this.padY,
    this.pad,
    this.gap,
    this.shadow,
    this.shadowTint,
    this.shadowX,
    this.shadowY,
    this.shadows,
    this.opacity,
    this.weight,
    this.uppercase,
    this.minHeight,
    this.width,
    this.height,
    this.minWidth,
    this.maxWidth,
    this.aspect,
    this.hovered,
    this.selected,
    this.focused,
    this.pressed,
    this.invalid,
    this.disabled,
  });

  /// The background colour.
  final Tint? fill;

  /// A background that blends these colours from the top-left corner to the
  /// bottom-right, drawn over [fill].
  final List<Tint>? gradient;

  /// The colour of text and icons inside.
  final Tint? ink;

  /// The colour of the outline. No outline is drawn without one.
  final Tint? border;

  /// How thick the outline is. One pixel when only [border] is given.
  final double? borderWidth;

  /// Whether the outline is a single line underneath instead of all round.
  final bool? underline;

  /// Corner radius. `Tokens.radius` when not given; 999 makes a pill.
  final double? radius;

  /// Each corner's own radius, instead of [radius] for all four.
  final Corners? corners;

  /// Whether what is inside is cut to the shape, corners included: a
  /// picture that fills a rounded card.
  final bool? clip;

  /// How much what is behind is blurred, in logical pixels: frosted glass.
  /// It shows where the [fill] lets it through, so give the fill a colour
  /// that is partly clear. What is inside is cut to the shape.
  final double? blur;

  /// A turn about the middle, in degrees, clockwise. It changes how the
  /// thing is drawn and not the room it takes, as do [scale], [moveX] and
  /// [moveY]; all four move smoothly between states.
  final double? rotate;

  /// How many times its size it is drawn at: 1 is as it is.
  final double? scale;

  /// How far right it is drawn from where it sits, in logical pixels.
  /// Negative is left.
  final double? moveX;

  /// How far down it is drawn from where it sits, in logical pixels.
  /// Negative is up.
  final double? moveY;

  /// How far toward the end of a line it is drawn from where it sits, as a
  /// share of its own width: 0.5 is half its width to the right, where
  /// words run left to right, and to the left where they run the other
  /// way. For a mark that hangs half over a corner.
  final double? shiftX;

  /// How far down it is drawn from where it sits, as a share of its own
  /// height. Negative is up.
  final double? shiftY;

  /// How much wider than what is inside a fill or an outline is drawn, on
  /// each side, when the look gives no side padding of its own. What a row
  /// uses, so that being selected does not move its words.
  final Gap? bleed;

  /// Whether it stays as small as what is inside it, at the start of the
  /// room it has, where its parent would stretch it: a label as wide as
  /// its words, in a column.
  final bool? hug;

  /// Space left and right of the content.
  final Gap? padX;

  /// Space above and below the content.
  final Gap? padY;

  /// Space between the children of a `Box`.
  final Gap? gap;

  /// How far the box seems to float above the page. Zero for none.
  final double? shadow;

  /// How see-through the whole box is, from 0 to 1.
  final double? opacity;

  /// How heavy the label of a button is.
  final FontWeight? weight;

  /// Whether the label of a button is shown in capitals.
  final bool? uppercase;

  /// The least height in logical pixels.
  final double? minHeight;

  /// An exact width in logical pixels.
  final double? width;

  /// An exact height in logical pixels.
  final double? height;

  /// The least width it is drawn at.
  final double? minWidth;

  /// The most width it takes, however much there is.
  final double? maxWidth;

  /// Its width divided by its height: 1 for a square, 16 / 9 for a film.
  /// The height follows the width.
  final double? aspect;

  /// Padding for each side on its own, in logical pixels, instead of
  /// [padX] and [padY].
  final Edges? pad;

  /// Which way the [gradient] runs, in degrees as a stylesheet counts
  /// them: 0 runs up, 90 to the right, 180 down. Left out, it runs from
  /// the top left corner to the bottom right.
  final double? gradientAngle;

  /// Where along the way each colour of the [gradient] sits, from 0 to 1,
  /// one for each colour. Left out, they are spread evenly.
  final List<double>? gradientStops;

  /// Whether the [gradient] goes outward from the middle, in a circle that
  /// reaches the nearer sides, instead of across. [gradientAngle] then says
  /// nothing.
  final bool? gradientRound;

  /// How thick the border is on each side, instead of [borderWidth] on
  /// all four. A side at 0 has none.
  final Edges? borderEdges;

  /// The shadow's colour, instead of a soft black.
  final Tint? shadowTint;

  /// How far right the shadow falls, in logical pixels. Left out, 0.
  final double? shadowX;

  /// How far down the shadow falls. Left out, half of [shadow].
  final double? shadowY;

  /// Several shadows, or one that falls inside the box, in place of
  /// [shadow]: each a [Shade]. The first is drawn on top.
  ///
  /// ```dart
  /// Style(shadows: [
  ///   Shade(2, y: 1),                                   // a tight one, close
  ///   Shade(24, y: 12, tint: Tint.color(Color(0x1F000000))), // a soft one, far
  ///   Shade(3, y: 1, inner: true),                      // pressed in
  /// ])
  /// ```
  ///
  /// An empty list is no shadow. A shadow inside the box is not eased
  /// from one state's look to the next; the ones outside are.
  final List<Shade>? shadows;

  /// What changes while the pointer is over it.
  final Style? hovered;

  /// What changes while it is the chosen one.
  final Style? selected;

  /// What changes while it has keyboard focus. Without this, a focused box
  /// gets the app's standard focus ring.
  final Style? focused;

  /// What changes while it is pressed.
  final Style? pressed;

  /// What changes while its content is not acceptable.
  final Style? invalid;

  /// What changes while it cannot be used.
  final Style? disabled;

  static Style? _layer(Style? under, Style? over) => under == null ? over : (over == null ? under : under.merge(over));

  /// This style with everything [over] says laid on top.
  Style merge(Style? over) {
    if (over == null) {
      return this;
    }
    return Style(
      fill: over.fill ?? fill,
      gradient: over.gradient ?? gradient,
      ink: over.ink ?? ink,
      border: over.border ?? border,
      borderWidth: over.borderWidth ?? borderWidth,
      underline: over.underline ?? underline,
      radius: over.radius ?? radius,
      corners: over.corners ?? corners,
      clip: over.clip ?? clip,
      blur: over.blur ?? blur,
      rotate: over.rotate ?? rotate,
      scale: over.scale ?? scale,
      moveX: over.moveX ?? moveX,
      moveY: over.moveY ?? moveY,
      shiftX: over.shiftX ?? shiftX,
      shiftY: over.shiftY ?? shiftY,
      hug: over.hug ?? hug,
      bleed: over.bleed ?? bleed,
      padX: over.padX ?? padX,
      padY: over.padY ?? padY,
      gap: over.gap ?? gap,
      shadow: over.shadow ?? shadow,
      opacity: over.opacity ?? opacity,
      weight: over.weight ?? weight,
      uppercase: over.uppercase ?? uppercase,
      minHeight: over.minHeight ?? minHeight,
      width: over.width ?? width,
      height: over.height ?? height,
      minWidth: over.minWidth ?? minWidth,
      maxWidth: over.maxWidth ?? maxWidth,
      aspect: over.aspect ?? aspect,
      pad: over.pad ?? pad,
      gradientAngle: over.gradientAngle ?? gradientAngle,
      gradientStops: over.gradientStops ?? gradientStops,
      gradientRound: over.gradientRound ?? gradientRound,
      borderEdges: over.borderEdges ?? borderEdges,
      shadowTint: over.shadowTint ?? shadowTint,
      shadowX: over.shadowX ?? shadowX,
      shadowY: over.shadowY ?? shadowY,
      shadows: over.shadows ?? shadows,
      hovered: _layer(hovered, over.hovered),
      selected: _layer(selected, over.selected),
      focused: _layer(focused, over.focused),
      pressed: _layer(pressed, over.pressed),
      invalid: _layer(invalid, over.invalid),
      disabled: _layer(disabled, over.disabled),
    );
  }

  /// Whether this look, in any of its states, turns, scales or moves.
  bool get moves =>
      rotate != null ||
      scale != null ||
      moveX != null ||
      moveY != null ||
      (hovered?.moves ?? false) ||
      (selected?.moves ?? false) ||
      (focused?.moves ?? false) ||
      (pressed?.moves ?? false) ||
      (invalid?.moves ?? false) ||
      (disabled?.moves ?? false);

  /// The look for [press]: this style with the changes of every state that
  /// applies. When several apply, the later of hovered, selected, focused,
  /// pressed, invalid and disabled wins.
  Style at(Press press) {
    var result = this;
    if (press.hovered) result = result.merge(hovered);
    if (press.selected) result = result.merge(selected);
    if (press.focused) result = result.merge(focused);
    if (press.pressed) result = result.merge(pressed);
    if (press.invalid) result = result.merge(invalid);
    if (!press.enabled) result = result.merge(disabled);
    return result;
  }
}

/// Draws [child] inside the box [style] describes for [press], moving
/// smoothly from one look to the next. Shared by `Box` and the built-in
/// components.
Widget styled({
  required BuildContext context,
  required Style style,
  required Widget child,
  Press press = const Press(),
  Duration? duration,
  bool calm = false,
}) {
  final Tokens tokens = TokenTheme.of(context);
  final Style look = style.at(press);
  final Color? ink = look.ink?.of(tokens);
  // How long a change takes: [duration] where given; none where [calm] and
  // the device asks for less motion. Asked for only where something eases,
  // so that a look with nothing to ease does not follow the device's
  // settings for nothing.
  Duration time() =>
      duration ?? (calm && (MediaQuery.maybeDisableAnimationsOf(context) ?? false) ? Duration.zero : tokens.motion);
  final bool clip = (look.clip ?? false) || (look.blur ?? 0) > 0;
  final double? aspect = look.aspect;
  final double? width = look.width;
  // With a width and a shape, the height is known.
  final double? height = look.height ?? (width != null && aspect != null && aspect > 0 ? width / aspect : null);
  final double? minWidth = look.minWidth;
  final double? maxWidth = look.maxWidth;
  final double? minHeight = look.minHeight;

  Widget content = child;
  if (look.weight != null || look.uppercase != null) {
    // Words inside are as heavy as the style says, and in capitals if it says so.
    content = TextScope(weight: look.weight, uppercase: look.uppercase, child: content);
  }
  if (ink != null) {
    // Text and icons inside take the ink colour.
    content = TokenTheme(
      tokens: tokens.copyWith(text: ink, muted: ink),
      child: content,
    );
  }
  final EdgeInsets padding = paddingOf(look, tokens);
  // No look of its own for focus: the app's standard ring.
  final BoxBorder? ring = press.focused && style.focused == null ? tokens.focusRing(true) : null;
  final bool shaped =
      look.fill?.of(tokens) != null ||
      (look.gradient?.length ?? 0) > 1 ||
      look.border?.of(tokens) != null ||
      ring != null;
  final bool sized = minHeight != null || minWidth != null || maxWidth != null || width != null || height != null;
  final bool painted = shaped || (look.shadows == null ? (look.shadow ?? 0) > 0 : look.shadows!.isNotEmpty);
  // Nothing to draw and nothing to hold: the child as it is, with nothing
  // round it.
  final bool plain =
      !painted &&
      !sized &&
      !clip &&
      padding == EdgeInsets.zero &&
      look.opacity == null &&
      (look.shiftX ?? 0) == 0 &&
      (look.shiftY ?? 0) == 0 &&
      aspect == null &&
      !style.moves;
  // A fill or an outline with no side padding of its own is drawn wider
  // than what is inside, where the look asks: a row's words stay in line
  // with the rows around it, and do not touch the edge of what is drawn
  // behind them.
  final Gap? bleed = look.bleed;
  final bool wider = bleed != null && shaped && look.padX == null && look.pad == null;
  // Only room and measures, the same in every state: nothing to ease from
  // one look to the next, so nothing that animates is built. A list of
  // rows is mostly these.
  final bool still =
      !painted &&
      !clip &&
      style.hovered == null &&
      style.pressed == null &&
      style.focused == null &&
      style.selected == null &&
      style.disabled == null &&
      style.invalid == null;

  Widget box;
  if (plain) {
    box = content;
  } else if (wider) {
    box = Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        PositionedDirectional(
          start: -tokens.size(bleed),
          end: -tokens.size(bleed),
          top: 0,
          bottom: 0,
          // Blurred here, so that the cut follows what is drawn and not the
          // narrower content.
          child: blurOf(
            look,
            tokens,
            child: DecoratedBox(
              decoration: decorationOf(look, tokens, border: ring),
              child: innerShadesOf(look, tokens, EdgeInsets.zero, context, const SizedBox.expand()),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.only(top: padding.top, bottom: padding.bottom),
          child: content,
        ),
      ],
    );
  } else if (still) {
    box = padding == EdgeInsets.zero ? content : Padding(padding: padding, child: content);
    if (sized) {
      box = ConstrainedBox(
        constraints: BoxConstraints(
          minWidth: width ?? minWidth ?? 0,
          maxWidth: width ?? maxWidth ?? double.infinity,
          minHeight: height ?? minHeight ?? 0,
          maxHeight: height ?? double.infinity,
        ),
        child: box,
      );
    }
    if (aspect != null && aspect > 0 && width == null && look.height == null) {
      box = AspectRatio(aspectRatio: aspect, child: box);
    }
  } else {
    box = AnimatedContainer(
      duration: time(),
      clipBehavior: clip ? Clip.antiAlias : Clip.none,
      padding: padding,
      constraints: !sized
          ? null
          : BoxConstraints(
              minWidth: width ?? minWidth ?? 0,
              maxWidth: width ?? maxWidth ?? double.infinity,
              minHeight: height ?? minHeight ?? 0,
              maxHeight: height ?? double.infinity,
            ),
      // Only where there is something to paint, or a shape to cut to.
      decoration: painted || clip ? decorationOf(look, tokens, border: ring) : null,
      child: innerShadesOf(look, tokens, padding, context, content),
    );
    if (aspect != null && aspect > 0 && width == null && look.height == null) {
      // As wide as there is room for, and as tall as that makes it.
      box = AspectRatio(aspectRatio: aspect, child: box);
    }
  }
  if (!plain) {
    box = withEffects(
      style: style,
      look: look,
      tokens: tokens,
      // Only what fades, slides or turns takes time.
      duration: look.opacity != null || (look.shiftX ?? 0) != 0 || (look.shiftY ?? 0) != 0 || style.moves
          ? time()
          : Duration.zero,
      direction: Directionality.maybeOf(context),
      blurred: !wider,
      child: box,
    );
  }
  if (look.hug ?? false) {
    box = Align(alignment: AlignmentDirectional.centerStart, widthFactor: 1, heightFactor: 1, child: box);
  }
  return box;
}

/// A child drawn with a [Style] and nothing else: no padding or fill of
/// its own, and nothing from the theme unless [slots] asks for it. What a component of your own is made of when a
/// `Box` would bring more than it should.
///
/// ```dart
/// Styled(
///   style: Style(fill: .primary, radius: 999, pad: Edges.symmetric(x: 7, y: 2), hug: true),
///   child: Text('New'),
/// )
/// ```
///
/// Inside a `Pressable`, pass on [press] so the style's hovered, pressed
/// and focused looks apply.
class Styled extends StatelessWidget {
  /// [child], drawn with [style].
  const Styled({
    super.key,
    this.base,
    this.slots = const <StyleSlot>[],
    this.style,
    this.press = const Press(),
    this.center = false,
    this.fit = false,
    this.child,
  });

  /// The component's own look, under the theme's and under [style]. For a
  /// component that the app's theme restyles: see [slots].
  final Style? base;

  /// Which of the theme's looks it takes, each laid over [base] in order:
  /// `[StyleSlot.button, StyleSlot.primaryButton]` for a primary button.
  final List<StyleSlot> slots;

  /// The look for this one use, over everything else.
  final Style? style;

  /// What is going on: hovered, pressed, focused, selected.
  final Press press;

  /// Whether what is inside sits in the middle of the room there is,
  /// instead of filling it: a mark in the middle of a row that stretches.
  final bool center;

  /// Whether what is inside is drawn smaller, never larger, when the room
  /// there is would not hold it: words in the middle of a ring. It sits in
  /// the middle of that room.
  final bool fit;

  /// What is drawn inside. Left out, the style is drawn alone, at the size
  /// it gives.
  final Widget? child;

  Widget _inside(Widget child) => fit
      ? FittedBox(fit: BoxFit.scaleDown, child: child)
      : (center ? Center(widthFactor: 1, heightFactor: 1, child: child) : child);

  @override
  Widget build(BuildContext context) {
    final Widget? child = this.child;
    if (base == null && style == null && slots.isEmpty) {
      // Nothing to draw: only where the child sits.
      return _inside(child ?? const SizedBox.shrink());
    }
    final Styles app = TokenTheme.of(context).styles;
    Style look = base ?? const Style();
    for (final StyleSlot slot in slots) {
      look = look.merge(app.of(slot));
    }
    return _build(context, look.merge(style));
  }

  Widget _build(BuildContext context, Style style) => styled(
    context: context,
    style: style,
    press: press,
    calm: true,
    child: child == null ? const SizedBox.shrink() : _inside(child!),
  );
}

/// The padding [look] asks for: each side's own where it gives [Style.pad],
/// and otherwise its [Style.padX] and [Style.padY].
EdgeInsets paddingOf(Style look, Tokens tokens) {
  final Gap? padX = look.padX;
  final Gap? padY = look.padY;
  return look.pad?.insets ??
      EdgeInsets.symmetric(
        horizontal: padX == null ? 0 : tokens.size(padX),
        vertical: padY == null ? 0 : tokens.size(padY),
      );
}

/// The corners [look] asks for, or [radius] all round where it does not
/// say. Null for a look that is only a line under.
BorderRadius? cornersOf(Style look, Tokens tokens, {double? radius}) => (look.underline ?? false)
    ? null
    : (look.corners?.borderRadius ?? BorderRadius.circular(look.radius ?? radius ?? tokens.radius));

/// What [look] draws behind its content: fill or gradient, border, corners
/// and shadow. Every component draws its look with this, so a part of a
/// style means the same wherever it is given.
///
/// [radius] and [borderWidth] are the component's own, for where the look
/// does not say. [border] is drawn instead of the look's, for a focus ring.
BoxDecoration decorationOf(Style look, Tokens tokens, {double? radius, double borderWidth = 1, BoxBorder? border}) {
  final bool underline = look.underline ?? false;
  final Color? line = look.border?.of(tokens);
  BoxBorder? edge = border;
  if (edge == null && line != null) {
    final Edges? sides = look.borderEdges;
    BorderSide side(double width) => width <= 0 ? BorderSide.none : BorderSide(color: line, width: width);
    edge = underline
        ? Border(bottom: side(look.borderWidth ?? borderWidth))
        : sides == null
        ? Border.fromBorderSide(side(look.borderWidth ?? borderWidth))
        : Border(left: side(sides.left), top: side(sides.top), right: side(sides.right), bottom: side(sides.bottom));
  }
  final List<Tint>? blend = look.gradient;
  final double shadow = look.shadow ?? 0;
  final List<Shade>? several = look.shadows;
  Gradient? gradient;
  if (blend != null && blend.length > 1 && (look.gradientRound ?? false)) {
    final List<double>? stops = look.gradientStops;
    // From the middle to the nearer sides, as a stylesheet's
    // `circle closest-side`.
    gradient = RadialGradient(
      stops: stops != null && stops.length == blend.length ? stops : null,
      colors: <Color>[for (final Tint tint in blend) tint.of(tokens) ?? const Color(0x00000000)],
    );
  } else if (blend != null && blend.length > 1) {
    final List<double>? stops = look.gradientStops;
    final double? angle = look.gradientAngle;
    // As a stylesheet counts: 0 runs up, and it turns clockwise.
    final double turn = (angle ?? 0) * math.pi / 180;
    gradient = LinearGradient(
      begin: angle == null ? Alignment.topLeft : Alignment(-math.sin(turn), math.cos(turn)),
      end: angle == null ? Alignment.bottomRight : Alignment(math.sin(turn), -math.cos(turn)),
      stops: stops != null && stops.length == blend.length ? stops : null,
      colors: <Color>[for (final Tint tint in blend) tint.of(tokens) ?? const Color(0x00000000)],
    );
  }
  final BoxDecoration box = BoxDecoration(
    color: look.fill?.of(tokens),
    gradient: gradient,
    borderRadius: cornersOf(look, tokens, radius: radius),
    border: edge,
    boxShadow: several != null
        ? <BoxShadow>[
            for (final Shade one in several)
              if (!one.inner)
                BoxShadow(
                  color: one.tint?.of(tokens) ?? const Color(0x29000000),
                  blurRadius: one.blur,
                  spreadRadius: one.spread,
                  offset: Offset(one.x, one.y),
                ),
          ]
        : shadow <= 0
        ? null
        : <BoxShadow>[
            BoxShadow(
              color: look.shadowTint?.of(tokens) ?? const Color(0x29000000),
              blurRadius: shadow * 2,
              offset: Offset(look.shadowX ?? 0, look.shadowY ?? shadow / 2),
            ),
          ],
  );
  // A shadow lies around a box, not under it: through a fill that can be
  // seen through it would show as a grey smear, so there it is cut to the
  // outside, as a stylesheet's is.
  final Color? fill = box.color;
  final bool seenThrough = gradient == null && (fill == null || fill.a < 1);
  return seenThrough && (box.boxShadow?.isNotEmpty ?? false) ? _OpenBox(box) : box;
}

/// A box whose fill can be seen through: its shadows are drawn around it
/// only.
class _OpenBox extends BoxDecoration {
  _OpenBox(BoxDecoration box)
    : super(
        color: box.color,
        image: box.image,
        border: box.border,
        borderRadius: box.borderRadius,
        boxShadow: box.boxShadow,
        gradient: box.gradient,
        backgroundBlendMode: box.backgroundBlendMode,
        shape: box.shape,
      );

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) =>
      _OpenBoxPainter(this, copyWith(boxShadow: const <BoxShadow>[]).createBoxPainter(onChanged));

  // On the way from or to another look it is still a box seen through.
  @override
  BoxDecoration? lerpFrom(Decoration? a, double t) {
    final BoxDecoration? between = super.lerpFrom(a, t);
    return between == null ? null : _OpenBox(between);
  }

  @override
  BoxDecoration? lerpTo(Decoration? b, double t) {
    final BoxDecoration? between = super.lerpTo(b, t);
    return between == null ? null : _OpenBox(between);
  }
}

class _OpenBoxPainter extends BoxPainter {
  _OpenBoxPainter(this.box, this.rest);

  final BoxDecoration box;
  final BoxPainter rest;

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final Size? size = configuration.size;
    final List<BoxShadow>? shadows = box.boxShadow;
    if (size != null && shadows != null && shadows.isNotEmpty) {
      final Rect rect = offset & size;
      final BorderRadius corners = (box.borderRadius ?? BorderRadius.zero).resolve(configuration.textDirection);
      canvas.save();
      canvas.clipPath(
        Path.combine(
          PathOperation.difference,
          Path()..addRect(rect.inflate(4096)),
          Path()..addRRect(corners.toRRect(rect)),
        ),
      );
      for (final BoxShadow shadow in shadows) {
        canvas.drawRRect(corners.toRRect(rect.shift(shadow.offset).inflate(shadow.spreadRadius)), shadow.toPaint());
      }
      canvas.restore();
    }
    rest.paint(canvas, offset, configuration);
  }

  @override
  void dispose() {
    rest.dispose();
    super.dispose();
  }
}

/// [child] with the shadows of [look] that fall inside the box drawn behind
/// it, or [child] as it is when there are none. [padding] is the room
/// between the box's edge and [child]: the shadows follow the edge.
Widget innerShadesOf(Style look, Tokens tokens, EdgeInsets padding, BuildContext context, Widget child) {
  final List<Shade>? several = look.shadows;
  if (several == null || !several.any((Shade one) => one.inner)) {
    return child;
  }
  return CustomPaint(
    painter: _InnerShades(
      <(Shade, Color)>[
        for (final Shade one in several)
          if (one.inner) (one, one.tint?.of(tokens) ?? const Color(0x29000000)),
      ],
      cornersOf(look, tokens) ?? BorderRadius.zero,
      padding,
    ),
    child: child,
  );
}

/// Shadows that fall inside a box: the box's own shape, moved and shrunk
/// as each shadow says, cut out of a fill and blurred, and kept to the box.
class _InnerShades extends CustomPainter {
  _InnerShades(this.shades, this.corners, this.padding);

  final List<(Shade, Color)> shades;
  final BorderRadius corners;
  final EdgeInsets padding;

  @override
  void paint(Canvas canvas, Size size) {
    // What is painted on is the child; the box reaches past it by its padding.
    final Rect box = Rect.fromLTRB(
      -padding.left,
      -padding.top,
      size.width + padding.right,
      size.height + padding.bottom,
    );
    final RRect shape = corners.toRRect(box);
    canvas.save();
    canvas.clipRRect(shape);
    // The last is lowest, as in a stylesheet.
    for (final (Shade one, Color color) in shades.reversed) {
      final double reach = one.blur * 2 + one.spread.abs() + one.x.abs() + one.y.abs() + 1;
      final Paint paint = Paint()..color = color;
      if (one.blur > 0) {
        paint.maskFilter = MaskFilter.blur(BlurStyle.normal, one.blur / 2);
      }
      canvas.drawDRRect(
        RRect.fromRectAndRadius(box.inflate(reach), Radius.zero),
        shape.shift(Offset(one.x, one.y)).deflate(one.spread),
        paint,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_InnerShades old) {
    if (old.corners != corners || old.padding != padding || old.shades.length != shades.length) {
      return true;
    }
    for (int i = 0; i < shades.length; i++) {
      if (old.shades[i] != shades[i]) {
        return true;
      }
    }
    return false;
  }
}

/// [child] with what [look] says beyond its decoration: blur of what is
/// behind, opacity, and the turn, scale and move. [style] is the look
/// before its states, which says whether any state moves it. With
/// [blurred] false the blur is left to the caller, with [blurOf].
Widget withEffects({
  required Style style,
  required Style look,
  required Tokens tokens,
  required Duration duration,
  required Widget child,
  double? radius,
  bool blurred = true,
  TextDirection? direction,
}) {
  Widget box = child;
  final double blur = blurred ? (look.blur ?? 0) : 0;
  if (blur > 0) {
    // What is behind, blurred, and only inside the shape.
    box = ClipRRect(
      borderRadius: cornersOf(look, tokens, radius: radius) ?? BorderRadius.zero,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: box,
      ),
    );
  }
  final double? opacity = look.opacity;
  if (opacity != null) {
    box = AnimatedOpacity(opacity: opacity.clamp(0, 1), duration: duration, child: box);
  }
  final double shiftX = look.shiftX ?? 0;
  final double shiftY = look.shiftY ?? 0;
  if (shiftX != 0 || shiftY != 0) {
    // Smoothly from one place to the next, as a knob slides.
    box = AnimatedSlide(
      // Toward the end of a line, whichever way lines run.
      offset: Offset(direction == TextDirection.rtl ? -shiftX : shiftX, shiftY),
      duration: duration,
      child: box,
    );
  }
  // Present whenever any state of the style moves it, so that the element
  // is the same one across states and the move is smooth.
  if (style.moves) {
    box = AnimatedContainer(
      duration: duration,
      transformAlignment: Alignment.center,
      transform: Matrix4.identity()
        ..translateByDouble(look.moveX ?? 0, look.moveY ?? 0, 0, 1)
        ..rotateZ((look.rotate ?? 0) * math.pi / 180)
        ..scaleByDouble(look.scale ?? 1, look.scale ?? 1, 1, 1),
      child: box,
    );
  }
  return box;
}

/// [child] over what is behind it, blurred as [look] says and cut to its
/// corners. [child] itself when the look asks for no blur.
Widget blurOf(Style look, Tokens tokens, {required Widget child, double? radius}) => withEffects(
  style: const Style(),
  look: Style(blur: look.blur, corners: look.corners, radius: look.radius, underline: look.underline),
  tokens: tokens,
  duration: Duration.zero,
  radius: radius,
  child: child,
);
