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
  const Tint.color(Color color) : _color = color, _role = null;

  const Tint._(int role) : _color = null, _role = role;

  final Color? _color;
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

  /// The colour under [tokens], or null for [none].
  Color? of(Tokens tokens) =>
      _color ??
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
    this.ink,
    this.border,
    this.borderWidth,
    this.underline,
    this.radius,
    this.corners,
    this.clip,
    this.blur,
    this.rotate,
    this.scale,
    this.moveX,
    this.moveY,
    this.padX,
    this.padY,
    this.gap,
    this.shadow,
    this.opacity,
    this.weight,
    this.uppercase,
    this.minHeight,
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
      padX: over.padX ?? padX,
      padY: over.padY ?? padY,
      gap: over.gap ?? gap,
      shadow: over.shadow ?? shadow,
      opacity: over.opacity ?? opacity,
      weight: over.weight ?? weight,
      uppercase: over.uppercase ?? uppercase,
      minHeight: over.minHeight ?? minHeight,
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
}) {
  final Tokens tokens = TokenTheme.of(context);
  final Style look = style.at(press);
  final bool underline = look.underline ?? false;
  final Color? ink = look.ink?.of(tokens);

  BoxBorder? border;
  final Color? line = look.border?.of(tokens);
  if (press.focused && style.focused == null) {
    // No look of its own for focus: the app's standard ring.
    border = tokens.focusRing(true);
  } else if (line != null) {
    final side = BorderSide(color: line, width: look.borderWidth ?? 1);
    border = underline ? Border(bottom: side) : Border.fromBorderSide(side);
  }

  final List<Tint>? blend = look.gradient;
  final double shadow = look.shadow ?? 0;
  final Gap? padX = look.padX;
  final Gap? padY = look.padY;
  final double? minHeight = look.minHeight;

  final BorderRadius? round = underline
      ? null
      : (look.corners?.borderRadius ?? BorderRadius.circular(look.radius ?? tokens.radius));
  final double blur = look.blur ?? 0;
  final bool clip = (look.clip ?? false) || blur > 0;

  Widget content = child;
  if (ink != null) {
    // Text and icons inside take the ink colour.
    content = TokenTheme(
      tokens: tokens.copyWith(text: ink, muted: ink),
      child: content,
    );
  }
  Widget box = AnimatedContainer(
    duration: duration ?? tokens.motion,
    clipBehavior: clip ? Clip.antiAlias : Clip.none,
    padding: EdgeInsets.symmetric(
      horizontal: padX == null ? 0 : tokens.size(padX),
      vertical: padY == null ? 0 : tokens.size(padY),
    ),
    constraints: minHeight == null ? null : BoxConstraints(minHeight: minHeight),
    decoration: BoxDecoration(
      color: look.fill?.of(tokens),
      gradient: blend == null || blend.length < 2
          ? null
          : LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[for (final Tint tint in blend) tint.of(tokens) ?? const Color(0x00000000)],
            ),
      borderRadius: round,
      border: border,
      boxShadow: shadow <= 0
          ? null
          : <BoxShadow>[
              BoxShadow(color: const Color(0x29000000), blurRadius: shadow * 2, offset: Offset(0, shadow / 2)),
            ],
    ),
    child: content,
  );
  if (blur > 0) {
    // What is behind, blurred, and only inside the shape.
    box = ClipRRect(
      borderRadius: round ?? BorderRadius.zero,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: box,
      ),
    );
  }
  final double? opacity = look.opacity;
  if (opacity != null) {
    box = AnimatedOpacity(opacity: opacity.clamp(0, 1), duration: duration ?? tokens.motion, child: box);
  }
  // Present whenever any state of the style moves it, so that the element
  // is the same one across states and the move is smooth.
  if (style.moves) {
    box = AnimatedContainer(
      duration: duration ?? tokens.motion,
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
