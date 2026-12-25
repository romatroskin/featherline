import 'package:flutter/widgets.dart';

import '../core/contrast.dart';

/// Spacing steps. Components take these instead of raw pixel values.
enum Gap {
  none(0),
  xs(1),
  sm(2),
  md(4),
  lg(6),
  xl(8);

  const Gap(this.units);

  /// How many spacing units this step is.
  final int units;
}

/// How much room there is, by width: a phone, a small tablet or split view,
/// or a tablet and larger.
enum SizeClass {
  compact,
  medium,
  expanded;

  /// The size class for a width in logical pixels.
  static SizeClass of(double width) => width < 600
      ? compact
      : width < 840
      ? medium
      : expanded;
}

/// Text roles. Components take these instead of raw text styles.
enum TextKind { title, heading, body, caption }

/// How every [Button] in the app looks, beyond its colours.
class ButtonLook {
  const ButtonLook({
    this.radius,
    this.paddingX = Gap.md,
    this.paddingY = Gap.sm,
    this.weight = FontWeight.w600,
    this.uppercase = false,
    this.outlineSecondary = false,
  });

  /// Corner radius, or null for [Tokens.radius]. A large value such as 999
  /// gives a pill.
  final double? radius;

  /// Space left and right of the label.
  final Gap paddingX;

  /// Space above and below the label.
  final Gap paddingY;

  /// How heavy the label is.
  final FontWeight weight;

  /// Whether the label is shown in capitals.
  final bool uppercase;

  /// Whether secondary buttons are drawn as an outline instead of a filled
  /// surface.
  final bool outlineSecondary;
}

/// How every `Input` in the app looks, beyond its colours.
class InputLook {
  const InputLook({this.radius, this.filled = true, this.underline = false});

  /// Corner radius, or null for [Tokens.radius].
  final double? radius;

  /// Whether the field has a surface-coloured background.
  final bool filled;

  /// Whether the field is marked by a line underneath instead of a border
  /// all round.
  final bool underline;
}

/// The design decisions of an app: colours, spacing, shape and type.
///
/// Every component reads its look from here, so a brand or a dark mode is a
/// different [Tokens] value and no component code changes.
class Tokens {
  const Tokens({
    required this.background,
    required this.surface,
    required this.text,
    required this.muted,
    required this.primary,
    required this.onPrimary,
    required this.danger,
    required this.border,
    this.unit = 4,
    this.radius = 12,
    this.contentWidth = 640,
    this.motion = const Duration(milliseconds: 200),
    this.fontFamily,
    this.button = const ButtonLook(),
    this.input = const InputLook(),
  });

  /// The look of buttons.
  final ButtonLook button;

  /// The look of text fields.
  final InputLook input;

  /// Page background.
  final Color background;

  /// Background of raised or grouped areas such as inputs.
  final Color surface;

  /// Main text.
  final Color text;

  /// Secondary text.
  final Color muted;

  /// Brand and action colour.
  final Color primary;

  /// Text and icons drawn on [primary].
  final Color onPrimary;

  /// Errors and destructive actions.
  final Color danger;

  /// Lines and outlines.
  final Color border;

  /// One spacing unit in logical pixels. [Gap] steps are multiples of it.
  final double unit;

  /// Corner radius of buttons, inputs and cards.
  final double radius;

  /// The widest a page's content gets, in logical pixels. On a tablet or
  /// desktop the content stays this wide and is centred, so lines of text
  /// and form fields do not stretch across the whole screen.
  final double contentWidth;

  /// How long the built-in transitions take: a loaded list fading in, an
  /// error appearing under a field, a checkbox filling. [Duration.zero]
  /// turns them off. They are also off when the device asks for reduced
  /// motion.
  final Duration motion;

  /// Font family, or null for the platform default.
  final String? fontFamily;

  static const Tokens light = Tokens(
    background: Color(0xFFFFFFFF),
    surface: Color(0xFFF2F4F7),
    text: Color(0xFF14161A),
    muted: Color(0xFF555D6B),
    primary: Color(0xFF2456E6),
    onPrimary: Color(0xFFFFFFFF),
    danger: Color(0xFFB3261E),
    border: Color(0xFFD5D9E0),
  );

  static const Tokens dark = Tokens(
    background: Color(0xFF101216),
    surface: Color(0xFF1B1E24),
    text: Color(0xFFF2F4F7),
    muted: Color(0xFFA6AFBD),
    primary: Color(0xFF8FB0FF),
    onPrimary: Color(0xFF0B1B45),
    danger: Color(0xFFFFB4AB),
    border: Color(0xFF3A404C),
  );

  /// These tokens with some values replaced.
  Tokens copyWith({
    Color? background,
    Color? surface,
    Color? text,
    Color? muted,
    Color? primary,
    Color? onPrimary,
    Color? danger,
    Color? border,
    double? unit,
    double? radius,
    double? contentWidth,
    Duration? motion,
    String? fontFamily,
    ButtonLook? button,
    InputLook? input,
  }) {
    return Tokens(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      text: text ?? this.text,
      muted: muted ?? this.muted,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      danger: danger ?? this.danger,
      border: border ?? this.border,
      unit: unit ?? this.unit,
      radius: radius ?? this.radius,
      contentWidth: contentWidth ?? this.contentWidth,
      motion: motion ?? this.motion,
      fontFamily: fontFamily ?? this.fontFamily,
      button: button ?? this.button,
      input: input ?? this.input,
    );
  }

  /// The outline that shows keyboard focus, or null when [focused] is
  /// false. Components you write yourself use it so focus looks the same
  /// everywhere.
  BoxBorder? focusRing(bool focused) => focused ? Border.all(color: text, width: 2) : null;

  /// The size of a spacing step in logical pixels.
  double size(Gap gap) => gap.units * unit;

  /// The text style for a role.
  TextStyle textStyle(TextKind kind) {
    final (double fontSize, FontWeight weight, Color color) = switch (kind) {
      .title => (28.0, FontWeight.w700, text),
      .heading => (20.0, FontWeight.w600, text),
      .body => (16.0, FontWeight.w400, text),
      .caption => (13.0, FontWeight.w400, muted),
    };
    return TextStyle(
      fontSize: fontSize,
      fontWeight: weight,
      color: color,
      height: 1.3,
      fontFamily: fontFamily,
      decoration: TextDecoration.none,
    );
  }

  /// Colour pairs that fail the WCAG AA text contrast minimum, described in
  /// words. Empty when the tokens are fine.
  List<String> contrastProblems() {
    final pairs = <(String, Color, String, Color)>[
      ('text', text, 'background', background),
      ('text', text, 'surface', surface),
      ('muted', muted, 'background', background),
      ('muted', muted, 'surface', surface),
      ('onPrimary', onPrimary, 'primary', primary),
      ('primary', primary, 'background', background),
      ('danger', danger, 'background', background),
    ];
    return <String>[
      for (final (String a, Color ca, String b, Color cb) in pairs)
        if (contrastRatio(ca.toARGB32(), cb.toARGB32()) < minimumTextContrast)
          '$a on $b has contrast '
              '${contrastRatio(ca.toARGB32(), cb.toARGB32()).toStringAsFixed(2)}, '
              'below $minimumTextContrast',
    ];
  }
}

/// Makes [Tokens] available to the components below it.
class TokenTheme extends InheritedWidget {
  const TokenTheme({super.key, required this.tokens, required super.child});

  final Tokens tokens;

  /// The tokens in effect at [context]. Falls back to [Tokens.light].
  static Tokens of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TokenTheme>()?.tokens ?? Tokens.light;

  @override
  bool updateShouldNotify(TokenTheme oldWidget) => tokens != oldWidget.tokens;
}
