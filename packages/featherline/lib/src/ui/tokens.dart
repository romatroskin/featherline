import 'package:flutter/widgets.dart';

import '../core/brand.dart';
import '../core/contrast.dart';
import 'style.dart';

/// Spacing steps. Components take these instead of raw pixel values.
enum Gap {
  /// No space.
  none(0),

  /// One unit: 4 pixels with the default tokens.
  xs(1),

  /// Two units: 8 pixels with the default tokens.
  sm(2),

  /// Four units: 16 pixels with the default tokens.
  md(4),

  /// Six units: 24 pixels with the default tokens.
  lg(6),

  /// Eight units: 32 pixels with the default tokens.
  xl(8);

  const Gap(this.units);

  /// How many spacing units this step is.
  final int units;
}

/// How much room there is, by width: a phone, a small tablet or split view,
/// or a tablet and larger.
enum SizeClass {
  /// Under 600 wide: a phone.
  compact,

  /// From 600 to under 840 wide: a small tablet or a split view.
  medium,

  /// 840 wide and above: a tablet, a desktop window.
  expanded;

  /// The size class for a width in logical pixels: [medium] from 600 and
  /// [expanded] from 840, unless told otherwise. A theme says where its
  /// own lie with `Tokens.mediumFrom` and `Tokens.expandedFrom`, and
  /// `Tokens.sizeClass` goes by those.
  static SizeClass of(double width, {double mediumFrom = 600, double expandedFrom = 840}) => width < mediumFrom
      ? compact
      : width < expandedFrom
      ? medium
      : expanded;
}

/// Text roles. Components take these instead of raw text styles.
enum TextKind {
  /// The one big line of a screen.
  title,

  /// The start of a section.
  heading,

  /// Everything else. The default.
  body,

  /// Small secondary text, in the muted colour.
  caption,
}

/// How words look: a text style of the app's own.
///
/// ```dart
/// const TextLook display = TextLook(size: 44, weight: FontWeight.w800, spacing: -1, height: 1.05);
/// const TextLook eyebrow = TextLook(size: 12, weight: FontWeight.w600, spacing: 1.2, uppercase: true, ink: .muted);
///
/// Text('Fly further', look: display)
/// ```
///
/// Every part is optional, and a part left out keeps what the text's kind
/// says. Give the app's four kinds their look in the theme, with [Texts].
class TextLook {
  /// A look for words.
  const TextLook({
    this.size,
    this.weight,
    this.height,
    this.spacing,
    this.font,
    this.ink,
    this.italic,
    this.uppercase,
    this.underline,
    this.scales,
  });

  /// The size of the letters in logical pixels.
  final double? size;

  /// How heavy the letters are.
  final FontWeight? weight;

  /// The height of a line, as a multiple of [size]: 1.3 by default.
  final double? height;

  /// Room added between letters, in logical pixels. Negative draws them
  /// closer.
  final double? spacing;

  /// The font family, instead of the theme's.
  final String? font;

  /// The colour, by its role in the theme.
  final Tint? ink;

  /// Whether the letters slant.
  final bool? italic;

  /// Whether the words are shown in capitals.
  final bool? uppercase;

  /// Whether a line is drawn under the words.
  final bool? underline;

  /// Whether the letters grow with the device's text size. Left out, they
  /// do. False for letters inside a shape that does not grow, such as the
  /// initials in a circle.
  final bool? scales;

  /// This look with [over] on top: what [over] says wins.
  TextLook merge(TextLook? over) => over == null
      ? this
      : TextLook(
          size: over.size ?? size,
          weight: over.weight ?? weight,
          height: over.height ?? height,
          spacing: over.spacing ?? spacing,
          font: over.font ?? font,
          ink: over.ink ?? ink,
          italic: over.italic ?? italic,
          uppercase: over.uppercase ?? uppercase,
          underline: over.underline ?? underline,
          scales: over.scales ?? scales,
        );

  /// [under] with this look laid over it, in the colours of [tokens].
  TextStyle over(TextStyle under, Tokens tokens) => under.copyWith(
    fontSize: size,
    fontWeight: weight,
    height: height,
    letterSpacing: spacing,
    fontFamily: font,
    color: ink?.of(tokens),
    fontStyle: italic == null ? null : (italic! ? FontStyle.italic : FontStyle.normal),
    decoration: underline == null ? null : (underline! ? TextDecoration.underline : TextDecoration.none),
  );
}

/// The look of the app's four kinds of text, set once in the theme:
///
/// ```dart
/// Tokens.light.copyWith(
///   texts: const Texts(
///     title: TextLook(size: 34, weight: FontWeight.w800, spacing: -0.5),
///     caption: TextLook(size: 12, spacing: 0.2),
///   ),
/// )
/// ```
class Texts {
  /// Looks for the kinds of text. One left out keeps Featherline's.
  const Texts({this.title, this.heading, this.body, this.caption});

  /// The look of [TextKind.title].
  final TextLook? title;

  /// The look of [TextKind.heading].
  final TextLook? heading;

  /// The look of [TextKind.body].
  final TextLook? body;

  /// The look of [TextKind.caption].
  final TextLook? caption;

  /// The look given for [kind], if any.
  TextLook? of(TextKind kind) => switch (kind) {
    .title => title,
    .heading => heading,
    .body => body,
    .caption => caption,
  };
}

/// A place in the theme's [Styles]: which of the app's looks a part of a
/// component takes, between the component's own look and one given for a
/// single use.
enum StyleSlot {
  /// Every button.
  button,

  /// A primary button.
  primaryButton,

  /// A secondary button.
  secondaryButton,

  /// A danger button.
  dangerButton,

  /// A text field.
  input,

  /// A box.
  box,

  /// A row.
  tile,

  /// A tick box.
  check,

  /// A switch.
  toggle,

  /// A page.
  page,
}

/// The app's look for the built-in components. Each style is laid over the
/// component's own, so it says only what the app changes.
///
/// ```dart
/// Tokens.light.copyWith(
///   styles: const Styles(
///     button: Style(radius: 999, uppercase: true),
///     secondaryButton: Style(fill: .none, border: .border),
///     input: Style(fill: .none, underline: true),
///   ),
/// )
/// ```
class Styles {
  /// Looks for the built-in components. Give only the ones that differ.
  const Styles({
    this.button,
    this.primaryButton,
    this.secondaryButton,
    this.dangerButton,
    this.input,
    this.box,
    this.tile,
    this.check,
    this.toggle,
    this.page,
  });

  /// Every `Tile`: the row's fill, corners, padding and border, and how it
  /// looks while `selected`, `hovered` or `pressed`.
  final Style? tile;

  /// Every `Check`: the box. Its `selected` look is the ticked one, and
  /// `ink` is the colour of the tick.
  final Style? check;

  /// Every `Switch`: the track. Its `selected` look is the one when on, and
  /// `ink` is the colour of the knob.
  final Style? toggle;

  /// Every `Page`: its background (`fill`) and the space at its sides
  /// (`padX`).
  final Style? page;

  /// Every button, whatever its kind.
  final Style? button;

  /// Primary buttons, on top of [button].
  final Style? primaryButton;

  /// Secondary buttons, on top of [button].
  final Style? secondaryButton;

  /// Danger buttons, on top of [button].
  final Style? dangerButton;

  /// Text fields.
  final Style? input;

  /// Every `Box`.
  final Style? box;

  /// The look the app gives [slot], if any.
  Style? of(StyleSlot slot) => switch (slot) {
    .button => button,
    .primaryButton => primaryButton,
    .secondaryButton => secondaryButton,
    .dangerButton => dangerButton,
    .input => input,
    .box => box,
    .tile => tile,
    .check => check,
    .toggle => toggle,
    .page => page,
  };
}

/// The design decisions of an app: colours, spacing, shape and type.
///
/// Every component reads its look from here, so a brand or a dark mode is a
/// different [Tokens] value and no component code changes.
class Tokens {
  /// A set of tokens. Start from [light] or [dark] and change what differs
  /// with [copyWith].
  const Tokens({
    required this.background,
    required this.surface,
    required this.text,
    required this.muted,
    required this.primary,
    required this.onPrimary,
    required this.danger,
    required this.border,
    Color? success,
    Color? warning,
    this.unit = 4,
    this.radius = 12,
    this.contentWidth = 640,
    this.mediumFrom = 600,
    this.expandedFrom = 840,
    this.motion = const Duration(milliseconds: 200),
    this.fontFamily,
    this.styles = const Styles(),
    this.texts = const Texts(),
  }) : _success = success,
       _warning = warning;

  /// The app's own look for the built-in components, laid over theirs.
  final Styles styles;

  /// The look of the four kinds of text. See [Texts].
  final Texts texts;

  /// Whether this is a dark theme: its background is nearer black than
  /// white. A [Tint.pair] shows its dark colour here.
  bool get isDark => background.computeLuminance() < 0.5;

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

  /// Errors and destructive actions. Also `success` and `warning`, which
  /// a theme may leave out.
  final Color danger;

  final Color? _success;
  final Color? _warning;

  /// Something went well or is in order: a saved change, a paid invoice.
  ///
  /// When the theme gives none, a green that reads on [background]: a dark
  /// one on a light page, a light one on a dark page.
  Color get success => _success ?? Color(successFor(background.toARGB32()));

  /// Something needs care but is not wrong yet: a trial about to end, a
  /// field worth a second look.
  ///
  /// When the theme gives none, an amber that reads on [background]: a dark
  /// one on a light page, a light one on a dark page.
  Color get warning => _warning ?? Color(warningFor(background.toARGB32()));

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

  /// The width from which there is room for more than a phone's layout: a
  /// small tablet, a split view. `Adaptive` shows its `medium` layout from
  /// here.
  final double mediumFrom;

  /// The width from which there is room for a tablet's or a desk's layout.
  /// `Adaptive` shows its `expanded` layout from here, and `Panes` its two
  /// side by side.
  final double expandedFrom;

  /// How much room [width] is, by this theme's [mediumFrom] and
  /// [expandedFrom].
  SizeClass sizeClass(double width) => SizeClass.of(width, mediumFrom: mediumFrom, expandedFrom: expandedFrom);

  /// How long the built-in transitions take: a loaded list fading in, an
  /// error appearing under a field, a checkbox filling. [Duration.zero]
  /// turns them off. They are also off when the device asks for reduced
  /// motion.
  final Duration motion;

  /// Font family, or null for the platform default.
  final String? fontFamily;

  /// A whole theme worked out from one [brand] colour: its light form, or
  /// with [dark] its dark form.
  ///
  /// The brand keeps its hue. Its lightness is moved only as far as it takes
  /// to be readable on the page; the page, its surfaces, borders and texts
  /// take a trace of the brand's hue; and every pair of colours that text is
  /// written with passes the contrast the check asks for, whatever the
  /// brand. Adjust the result with [copyWith].
  ///
  /// ```dart
  /// final lightTheme = Tokens.from(const Color(0xFF7A3EF0));
  /// final darkTheme = Tokens.from(const Color(0xFF7A3EF0), dark: true);
  /// ```
  ///
  /// Preen, at featherline.puffpuff.dev/preen, shows the result as you pick.
  factory Tokens.from(Color brand, {bool dark = false}) {
    final BrandTheme made = brandTheme(brand.toARGB32(), dark: dark);
    return Tokens(
      background: Color(made.background),
      surface: Color(made.surface),
      text: Color(made.text),
      muted: Color(made.muted),
      primary: Color(made.primary),
      onPrimary: Color(made.onPrimary),
      danger: Color(made.danger),
      border: Color(made.border),
    );
  }

  /// The default light theme.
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

  /// The default dark theme.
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
    Color? success,
    Color? warning,
    double? unit,
    double? radius,
    double? contentWidth,
    double? mediumFrom,
    double? expandedFrom,
    Duration? motion,
    String? fontFamily,
    Styles? styles,
    Texts? texts,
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
      // Left out, they stay left out, and follow the new background.
      success: success ?? _success,
      warning: warning ?? _warning,
      unit: unit ?? this.unit,
      radius: radius ?? this.radius,
      contentWidth: contentWidth ?? this.contentWidth,
      mediumFrom: mediumFrom ?? this.mediumFrom,
      expandedFrom: expandedFrom ?? this.expandedFrom,
      motion: motion ?? this.motion,
      fontFamily: fontFamily ?? this.fontFamily,
      styles: styles ?? this.styles,
      texts: texts ?? this.texts,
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
    final TextStyle base = TextStyle(
      fontSize: fontSize,
      fontWeight: weight,
      color: color,
      height: 1.3,
      fontFamily: fontFamily,
      decoration: TextDecoration.none,
    );
    return texts.of(kind)?.over(base, this) ?? base;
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
      ('success', success, 'background', background),
      ('warning', warning, 'background', background),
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
  /// Provides [tokens] to [child].
  const TokenTheme({super.key, required this.tokens, required super.child});

  /// The tokens in effect below.
  final Tokens tokens;

  /// The tokens in effect at [context]. Falls back to [Tokens.light].
  static Tokens of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TokenTheme>()?.tokens ?? Tokens.light;

  @override
  bool updateShouldNotify(TokenTheme oldWidget) => tokens != oldWidget.tokens;
}

/// What a `Style` says of the words inside it: how heavy they are and
/// whether they are in capitals. A `Text` below takes these unless its own
/// look says otherwise, as it takes the style's ink.
class TextScope extends InheritedWidget {
  /// Words below are [weight] heavy and, with [uppercase], in capitals.
  const TextScope({super.key, this.weight, this.uppercase, required super.child});

  /// How heavy the letters are. Null leaves them as they are.
  final FontWeight? weight;

  /// Whether the words are shown in capitals. Null leaves them as they are.
  final bool? uppercase;

  /// The scope in effect at [context], if any.
  static TextScope? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<TextScope>();

  @override
  bool updateShouldNotify(TextScope oldWidget) => weight != oldWidget.weight || uppercase != oldWidget.uppercase;
}
