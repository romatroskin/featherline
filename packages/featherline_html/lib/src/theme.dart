// The theme's twins: the same names an app writes its theme with, which
// here become a stylesheet. Tokens become CSS variables, a `Style` becomes
// a rule, and its states become the selectors a browser already has.
part of 'twins.dart';

/// A colour, as `0xAARRGGBB`: the twin of Flutter's `Color` for what an
/// app's theme does with it, which is to name one.
class Color {
  const Color(this.value);

  const Color.fromARGB(int a, int r, int g, int b)
    : value = ((a & 0xff) << 24) | ((r & 0xff) << 16) | ((g & 0xff) << 8) | (b & 0xff);

  final int value;

  /// As CSS writes it.
  String get css {
    final int alpha = (value >> 24) & 0xff;
    final String rgb = (value & 0xFFFFFF).toRadixString(16).padLeft(6, '0');
    return alpha == 0xff ? '#$rgb' : '#$rgb${alpha.toRadixString(16).padLeft(2, '0')}';
  }

  @override
  bool operator ==(Object other) => other is Color && other.value == value;

  @override
  int get hashCode => value.hashCode;
}

/// How heavy letters are.
class FontWeight {
  const FontWeight._(this.value);

  final int value;

  static const FontWeight w100 = FontWeight._(100);
  static const FontWeight w200 = FontWeight._(200);
  static const FontWeight w300 = FontWeight._(300);
  static const FontWeight w400 = FontWeight._(400);
  static const FontWeight w500 = FontWeight._(500);
  static const FontWeight w600 = FontWeight._(600);
  static const FontWeight w700 = FontWeight._(700);
  static const FontWeight w800 = FontWeight._(800);
  static const FontWeight w900 = FontWeight._(900);
  static const FontWeight normal = w400;
  static const FontWeight bold = w700;
}

/// How a column lines its children up across it.
enum CrossAxisAlignment { start, end, center, stretch }

/// A colour by its role in the theme, or one given outright.
class Tint {
  const Tint.color(Color color) : _color = color, _role = null;

  const Tint._(String role) : _color = null, _role = role;

  final Color? _color;
  final String? _role;

  static const Tint none = Tint._('');
  static const Tint background = Tint._('background');
  static const Tint surface = Tint._('surface');
  static const Tint primary = Tint._('primary');
  static const Tint onPrimary = Tint._('on-primary');
  static const Tint text = Tint._('text');
  static const Tint muted = Tint._('muted');
  static const Tint danger = Tint._('danger');
  static const Tint border = Tint._('border');
  static const Tint success = Tint._('success');
  static const Tint warning = Tint._('warning');

  /// As CSS writes it: the theme's variable, so that light and dark follow.
  String get css => _color?.css ?? (_role!.isEmpty ? 'transparent' : 'var(--$_role)');
}

/// How round each corner is, where they are not all the same, as
/// Featherline's `Corners`. A corner left out is square.
class Corners {
  const Corners({this.topLeft = 0, this.topRight = 0, this.bottomRight = 0, this.bottomLeft = 0});
  const Corners.top(double radius) : this(topLeft: radius, topRight: radius);
  const Corners.bottom(double radius) : this(bottomLeft: radius, bottomRight: radius);
  const Corners.left(double radius) : this(topLeft: radius, bottomLeft: radius);
  const Corners.right(double radius) : this(topRight: radius, bottomRight: radius);

  final double topLeft;
  final double topRight;
  final double bottomRight;
  final double bottomLeft;
}

/// How one component looks, as in Featherline: every part is optional,
/// and what is left out keeps the component's own look.
class Style {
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

  final Tint? fill;
  final List<Tint>? gradient;
  final Tint? ink;
  final Tint? border;
  final double? borderWidth;
  final bool? underline;
  final double? radius;
  final Corners? corners;
  final bool? clip;
  final double? blur;
  final double? rotate;
  final double? scale;
  final double? moveX;
  final double? moveY;
  final Gap? padX;
  final Gap? padY;
  final Gap? gap;
  final double? shadow;
  final double? opacity;
  final FontWeight? weight;
  final bool? uppercase;
  final double? minHeight;
  final Style? hovered;
  final Style? selected;
  final Style? focused;
  final Style? pressed;
  final Style? invalid;
  final Style? disabled;

  /// What this says of the component itself, as CSS declarations. For a
  /// [tile], padding of its own means the row is not drawn wider than its
  /// words, as it is when it has only a fill.
  String _own({bool tile = false}) {
    final StringBuffer out = StringBuffer();
    String px(double value) => value == value.roundToDouble() ? '${value.round()}px' : '${value}px';
    if (gradient != null && gradient!.length > 1) {
      out.write('background:linear-gradient(135deg,${gradient!.map((Tint t) => t.css).join(',')});');
    } else if (fill != null) {
      out.write('background:${fill!.css};');
    }
    if (ink != null) out.write('color:${ink!.css};');
    if (underline ?? false) {
      // A line under it and nothing round it, as a field on paper.
      out.write(
        'border-style:solid;border-width:0 0 ${px(borderWidth ?? 1)} 0;'
        'border-color:${(border ?? Tint.border).css};border-radius:0;',
      );
    } else if (border != null || borderWidth != null) {
      out.write('border:${px(borderWidth ?? 1)} solid ${(border ?? Tint.border).css};');
    }
    if (!(underline ?? false)) {
      if (corners != null) {
        final Corners c = corners!;
        out.write('border-radius:${px(c.topLeft)} ${px(c.topRight)} ${px(c.bottomRight)} ${px(c.bottomLeft)};');
      } else if (radius != null) {
        out.write('border-radius:${px(radius!)};');
      }
    }
    if (blur != null) {
      // What is behind, blurred, inside the shape.
      final String how = blur! > 0 ? 'blur(${px(blur!)})' : 'none';
      out.write('-webkit-backdrop-filter:$how;backdrop-filter:$how;');
    }
    if (clip != null || (blur ?? 0) > 0) {
      out.write('overflow:${(clip ?? false) || (blur ?? 0) > 0 ? 'hidden' : 'visible'};');
    }
    // Each on its own, so that a state which says one keeps the others:
    // the browser moves, then turns, then scales, as the app does.
    if (moveX != null || moveY != null) out.write('translate:${px(moveX ?? 0)} ${px(moveY ?? 0)};');
    if (rotate != null) out.write('rotate:${rotate == rotate!.roundToDouble() ? rotate!.round() : rotate}deg;');
    if (scale != null) out.write('scale:$scale;');
    if (padX != null) {
      out.write('padding-inline:calc(var(--unit)*${padX!.units});${tile ? 'margin-inline:0;' : ''}');
    }
    if (padY != null) out.write('padding-block:calc(var(--unit)*${padY!.units});');
    if (gap != null) out.write('gap:calc(var(--unit)*${gap!.units});');
    if (shadow != null) {
      // As the app draws it: twice as soft as it is deep, and a sixth dark.
      out.write(
        shadow == 0 ? 'box-shadow:none;' : 'box-shadow:0 ${px(shadow! / 2)} ${px(shadow! * 2)} rgb(0 0 0/.16);',
      );
    }
    if (opacity != null) out.write('opacity:$opacity;');
    if (weight != null) out.write('font-weight:${weight!.value};');
    if (uppercase != null) out.write('text-transform:${uppercase! ? 'uppercase' : 'none'};');
    if (minHeight != null) out.write('min-height:${px(minHeight!)};');
    return out.toString();
  }

  /// The rules for [selector]: its own look, and each state as the
  /// selector a browser already has for it.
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

  String rules(String selector, {bool tile = false}) {
    final StringBuffer out = StringBuffer();
    void rule(String suffix, Style? style) {
      final String own = style?._own(tile: tile) ?? '';
      if (own.isNotEmpty) {
        // A list of selectors, each with the state on it.
        out.write(
          '${selector.split(',').map((String one) => suffix.split(',').map((String s) => '$one$s').join(',')).join(',')}{$own}',
        );
      }
    }

    rule('', this);
    if (moves) {
      // Smoothly between states, as the app does.
      out.write(
        '${selector.split(',').join(',')}{transition:translate var(--motion),rotate var(--motion),scale var(--motion),'
        'background-color var(--motion),opacity var(--motion);}',
      );
    }
    rule(':hover', hovered);
    rule('[aria-current],:checked', selected);
    rule(':focus-visible', focused);
    rule(':active', pressed);
    rule('[aria-invalid]', invalid);
    rule('[disabled],[aria-disabled]', disabled);
    return out.toString();
  }
}

/// The look of each kind of component across an app, as in Featherline.
class Styles {
  const Styles({
    this.tile,
    this.check,
    this.toggle,
    this.page,
    this.button,
    this.primaryButton,
    this.secondaryButton,
    this.dangerButton,
    this.input,
    this.box,
  });

  final Style? tile;
  final Style? check;
  final Style? toggle;
  final Style? page;
  final Style? button;
  final Style? primaryButton;
  final Style? secondaryButton;
  final Style? dangerButton;
  final Style? input;
  final Style? box;

  String get _css =>
      '${tile?.rules('.fl-tile', tile: true) ?? ''}'
      '${check?.rules('.fl-check') ?? ''}'
      '${toggle?.rules('.fl-switch') ?? ''}'
      '${page?.rules('.fl-page') ?? ''}'
      '${button?.rules('.fl-button') ?? ''}'
      '${primaryButton?.rules('.fl-button.fl-primary') ?? ''}'
      '${secondaryButton?.rules('.fl-button.fl-secondary') ?? ''}'
      '${dangerButton?.rules('.fl-button.fl-danger') ?? ''}'
      '${input?.rules('.fl-field input,.fl-field textarea') ?? ''}'
      '${box?.rules('.fl-box') ?? ''}';
}

/// An app's theme, as in Featherline: its colours, its measures, and the
/// look of its components.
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
    Color? success,
    Color? warning,
    this.unit = 4,
    this.radius = 12,
    this.contentWidth = 640,
    this.motion = const Duration(milliseconds: 200),
    this.fontFamily,
    this.styles = const Styles(),
  }) : _success = success,
       _warning = warning;

  /// The theme made from one brand colour, as Featherline makes it.
  factory Tokens.from(Color brand, {bool dark = false}) {
    final core.BrandTheme theme = core.brandTheme(brand.value, dark: dark);
    return Tokens(
      background: Color(theme.background),
      surface: Color(theme.surface),
      text: Color(theme.text),
      muted: Color(theme.muted),
      primary: Color(theme.primary),
      onPrimary: Color(theme.onPrimary),
      danger: Color(theme.danger),
      border: Color(theme.border),
      success: Color(theme.success),
      warning: Color(theme.warning),
    );
  }

  final Color background;
  final Color surface;
  final Color text;
  final Color muted;
  final Color primary;
  final Color onPrimary;
  final Color danger;
  final Color border;
  final Color? _success;
  final Color? _warning;
  final double unit;
  final double radius;
  final double contentWidth;
  final Duration motion;
  final String? fontFamily;
  final Styles styles;

  bool get _isDark =>
      ((background.value >> 16) & 0xff) + ((background.value >> 8) & 0xff) + (background.value & 0xff) < 384;

  /// Green that can be read on this theme's page.
  Color get success => _success ?? Color(_isDark ? 0xFF7EE2A8 : 0xFF176F3A);

  /// Amber that can be read on this theme's page.
  Color get warning => _warning ?? Color(_isDark ? 0xFFFFD479 : 0xFF8A5A00);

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
    Duration? motion,
    String? fontFamily,
    Styles? styles,
  }) => Tokens(
    background: background ?? this.background,
    surface: surface ?? this.surface,
    text: text ?? this.text,
    muted: muted ?? this.muted,
    primary: primary ?? this.primary,
    onPrimary: onPrimary ?? this.onPrimary,
    danger: danger ?? this.danger,
    border: border ?? this.border,
    success: success ?? _success,
    warning: warning ?? _warning,
    unit: unit ?? this.unit,
    radius: radius ?? this.radius,
    contentWidth: contentWidth ?? this.contentWidth,
    motion: motion ?? this.motion,
    fontFamily: fontFamily ?? this.fontFamily,
    styles: styles ?? this.styles,
  );

  String get _variables {
    String px(double value) => value == value.roundToDouble() ? '${value.round()}px' : '${value}px';
    return '--background:${background.css};--surface:${surface.css};--text:${text.css};--muted:${muted.css};'
        '--primary:${primary.css};--on-primary:${onPrimary.css};--danger:${danger.css};--border:${border.css};'
        '--success:${success.css};--warning:${warning.css};'
        '--unit:${px(unit)};--radius:${px(radius)};--content:${px(contentWidth)};'
        '--motion:${motion.inMilliseconds}ms'
        '${fontFamily == null ? '' : ';--font:${jsonEncode(fontFamily)}'}';
  }
}

/// The stylesheet: what [light] and [dark] say as variables, then [base],
/// the components' own looks, then the rules the themes' `styles` give
/// each kind of component, which is the order the app applies them in.
/// The dark theme applies where the reader's device asks for dark.
String themeCss(Tokens light, Tokens dark, {String base = ''}) {
  final String lightRules = light.styles._css;
  final String darkRules = dark.styles._css;
  return ':root{${light._variables}}'
      '@media (prefers-color-scheme:dark){:root{${dark._variables}}}'
      '$base'
      '$lightRules'
      '${darkRules.isEmpty || darkRules == lightRules ? '' : '@media (prefers-color-scheme:dark){$darkRules}'}';
}
