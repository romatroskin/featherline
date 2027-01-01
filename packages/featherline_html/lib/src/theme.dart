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

/// Which side lines of text keep to: the twin of Flutter's `TextAlign`.
enum TextAlign { left, right, center, justify, start, end }

/// A measure for each side, in pixels, as Featherline's `Edges`.
class Edges {
  const Edges({this.left = 0, this.top = 0, this.right = 0, this.bottom = 0});
  const Edges.all(double value) : this(left: value, top: value, right: value, bottom: value);
  const Edges.symmetric({double x = 0, double y = 0}) : this(left: x, top: y, right: x, bottom: y);

  final double left;
  final double top;
  final double right;
  final double bottom;

  String get _css => '${_num(top)}px ${_num(right)}px ${_num(bottom)}px ${_num(left)}px';
}

String _num(double value) => value == value.roundToDouble() ? '${value.round()}' : '$value';

/// How words look, as Featherline's `TextLook`: every part is optional.
class TextLook {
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

  final double? size;
  final FontWeight? weight;
  final double? height;
  final double? spacing;
  final String? font;
  final Tint? ink;
  final bool? italic;
  final bool? uppercase;
  final bool? underline;

  /// Whether the letters grow with the reader's text size. A page leaves
  /// that to the browser.
  final bool? scales;

  /// As declarations of a stylesheet.
  String get css =>
      '${size == null ? '' : 'font-size:${_num(size!)}px;'}'
      '${weight == null ? '' : 'font-weight:${weight!.value};'}'
      '${height == null ? '' : 'line-height:${_num(height!)};'}'
      '${spacing == null ? '' : 'letter-spacing:${_num(spacing!)}px;'}'
      '${font == null ? '' : 'font-family:${jsonEncode(font)},var(--font,system-ui),sans-serif;'}'
      '${ink == null ? '' : 'color:${ink!.css};'}'
      '${italic == null ? '' : 'font-style:${italic! ? 'italic' : 'normal'};'}'
      '${uppercase == null ? '' : 'text-transform:${uppercase! ? 'uppercase' : 'none'};'}'
      '${underline == null ? '' : 'text-decoration:${underline! ? 'underline' : 'none'};'}';
}

/// The look of the four kinds of text, as Featherline's `Texts`.
class Texts {
  const Texts({this.title, this.heading, this.body, this.caption});

  final TextLook? title;
  final TextLook? heading;
  final TextLook? body;
  final TextLook? caption;

  String get _css =>
      '${title == null ? '' : '.fl-title{${title!.css}}'}'
      '${heading == null ? '' : '.fl-heading{${heading!.css}}'}'
      '${body == null ? '' : '.fl-body{${body!.css}}'}'
      '${caption == null ? '' : '.fl-caption{${caption!.css}}'}';
}

/// One shadow of a box, as Featherline's `Shade`: a stylesheet's own
/// `box-shadow`, and `inset` when it falls inside.
class Shade {
  const Shade(this.blur, {this.x = 0, this.y = 0, this.spread = 0, this.tint, this.inner = false});

  final double blur;
  final double x;
  final double y;
  final double spread;
  final Tint? tint;
  final bool inner;
}

/// A colour by its role in the theme, or one given outright.
class Tint {
  const Tint.color(Color color) : _color = color, _dark = null, _role = null;

  /// A colour of the app's own that follows light and dark.
  const Tint.pair(Color light, Color dark) : _color = light, _dark = dark, _role = null;

  const Tint._(String role) : _color = null, _dark = null, _role = role;

  final Color? _color;
  final Color? _dark;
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

  /// The colour of the words around.
  static const Tint ink = Tint._('\u0000ink');

  /// As CSS writes it: the theme's variable, so that light and dark follow.
  String get css => _role == '\u0000ink'
      ? 'currentColor'
      : _dark != null
      ? 'light-dark(${_color!.css},${_dark.css})'
      : (_color?.css ?? (_role!.isEmpty ? 'transparent' : 'var(--$_role)'));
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
  final double? shiftX;
  final double? shiftY;
  final bool? hug;
  final Gap? bleed;
  final Gap? padX;
  final Gap? padY;
  final Gap? gap;
  final double? shadow;
  final double? opacity;
  final FontWeight? weight;
  final bool? uppercase;
  final double? minHeight;
  final double? width;
  final double? height;
  final double? minWidth;
  final double? maxWidth;
  final double? aspect;
  final Edges? pad;
  final double? gradientAngle;
  final List<double>? gradientStops;
  final bool? gradientRound;
  final Edges? borderEdges;
  final Tint? shadowTint;
  final List<Shade>? shadows;
  final double? shadowX;
  final double? shadowY;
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
      final List<double>? stops = gradientStops != null && gradientStops!.length == gradient!.length
          ? gradientStops
          : null;
      final List<String> colours = <String>[
        for (int i = 0; i < gradient!.length; i++)
          '${gradient![i].css}${stops == null ? '' : ' ${_num(stops[i] * 100)}%'}',
      ];
      // Left out, from the top left corner to the bottom right.
      final String way = gradientAngle == null ? 'to bottom right' : '${_num(gradientAngle!)}deg';
      out.write(
        (gradientRound ?? false)
            ? 'background:radial-gradient(circle closest-side,${colours.join(',')});'
            : 'background:linear-gradient($way,${colours.join(',')});',
      );
    } else if (fill != null) {
      out.write('background:${fill!.css};');
    }
    // As in the app: under an ink, quieter words take it too.
    if (ink != null) out.write('color:${ink!.css};--muted:${ink!.css};');
    if (underline ?? false) {
      // A line under it and nothing round it, as a field on paper.
      out.write(
        'border-style:solid;border-width:0 0 ${px(borderWidth ?? 1)} 0;'
        'border-color:${(border ?? Tint.border).css};border-radius:0;',
      );
    } else if (borderEdges != null) {
      out.write('border-style:solid;border-width:${borderEdges!._css};border-color:${(border ?? Tint.border).css};');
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
    if (moveX != null || moveY != null || shiftX != null || shiftY != null) {
      // A share of its own size, toward the end of a line whichever way lines
      // run, and then the pixels.
      String along(double? share, double? pixels, {bool across = false}) {
        final String part = share == null || share == 0
            ? ''
            : (across ? 'calc(${_num(share * 100)}%*var(--dir,1))' : '${_num(share * 100)}%');
        if (part.isEmpty) {
          return px(pixels ?? 0);
        }
        return pixels == null || pixels == 0 ? part : 'calc($part + ${px(pixels)})';
      }

      out.write('translate:${along(shiftX, moveX, across: true)} ${along(shiftY, moveY)};');
    }
    // A width of its own is not stretched by a column, and a row is not disturbed.
    if (hug != null) out.write(hug! ? 'width:fit-content;' : 'width:auto;');
    if (rotate != null) out.write('rotate:${rotate == rotate!.roundToDouble() ? rotate!.round() : rotate}deg;');
    if (scale != null) out.write('scale:$scale;');
    // Drawn that much wider than what is inside, on each side: room inside
    // and the same taken back outside. Side padding of its own, below,
    // undoes it.
    if (bleed != null) {
      out.write('margin-inline:calc(var(--unit)*-${bleed!.units});padding-inline:calc(var(--unit)*${bleed!.units});');
    }
    if (padX != null) {
      out.write('padding-inline:calc(var(--unit)*${padX!.units});${tile ? 'margin-inline:0;' : ''}');
    }
    if (padY != null) out.write('padding-block:calc(var(--unit)*${padY!.units});');
    if (pad != null) out.write('padding:${pad!._css};${tile ? 'margin-inline:0;' : ''}');
    if (width != null) out.write('width:${px(width!)};');
    if (height != null) out.write('height:${px(height!)};');
    if (minWidth != null) out.write('min-width:${px(minWidth!)};');
    if (maxWidth != null) out.write('max-width:${px(maxWidth!)};');
    if (aspect != null) out.write('aspect-ratio:${_num(aspect!)};');
    if (width != null || height != null || maxWidth != null) out.write('box-sizing:border-box;');
    if (gap != null) out.write('gap:calc(var(--unit)*${gap!.units});');
    if (shadows != null) {
      // Each as a stylesheet says it, the first on top.
      out.write(
        shadows!.isEmpty
            ? 'box-shadow:none;'
            : 'box-shadow:${shadows!.map((Shade one) => '${one.inner ? 'inset ' : ''}${px(one.x)} ${px(one.y)} ${px(one.blur)} ${px(one.spread)} ${one.tint?.css ?? 'rgb(0 0 0/.16)'}').join(',')};',
      );
    } else if (shadow != null) {
      // As the app draws it: twice as soft as it is deep, and a sixth dark.
      out.write(
        shadow == 0
            ? 'box-shadow:none;'
            : 'box-shadow:${shadowX == null ? '0' : px(shadowX!)} ${px(shadowY ?? shadow! / 2)} ${px(shadow! * 2)} '
                  '${shadowTint?.css ?? 'rgb(0 0 0/.16)'};',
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
  static Style? _layer(Style? under, Style? over) => under == null ? over : (over == null ? under : under.merge(over));

  /// This look with [over] on top: what [over] says wins, part by part.
  Style merge(Style? over) => over == null
      ? this
      : Style(
          fill: over.fill ?? fill,
          gradient: over.gradient ?? gradient,
          gradientAngle: over.gradientAngle ?? gradientAngle,
          gradientStops: over.gradientStops ?? gradientStops,
          gradientRound: over.gradientRound ?? gradientRound,
          ink: over.ink ?? ink,
          border: over.border ?? border,
          borderWidth: over.borderWidth ?? borderWidth,
          borderEdges: over.borderEdges ?? borderEdges,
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
          pad: over.pad ?? pad,
          gap: over.gap ?? gap,
          shadow: over.shadow ?? shadow,
          shadowTint: over.shadowTint ?? shadowTint,
          shadows: over.shadows ?? shadows,
          shadowX: over.shadowX ?? shadowX,
          shadowY: over.shadowY ?? shadowY,
          opacity: over.opacity ?? opacity,
          weight: over.weight ?? weight,
          uppercase: over.uppercase ?? uppercase,
          minHeight: over.minHeight ?? minHeight,
          width: over.width ?? width,
          height: over.height ?? height,
          minWidth: over.minWidth ?? minWidth,
          maxWidth: over.maxWidth ?? maxWidth,
          aspect: over.aspect ?? aspect,
          hovered: _layer(hovered, over.hovered),
          selected: _layer(selected, over.selected),
          focused: _layer(focused, over.focused),
          pressed: _layer(pressed, over.pressed),
          invalid: _layer(invalid, over.invalid),
          disabled: _layer(disabled, over.disabled),
        );

  /// Whether this look, in any of its states, turns, scales or moves.
  bool get moves =>
      rotate != null ||
      scale != null ||
      moveX != null ||
      moveY != null ||
      shiftX != null ||
      shiftY != null ||
      (hovered?.moves ?? false) ||
      (selected?.moves ?? false) ||
      (focused?.moves ?? false) ||
      (pressed?.moves ?? false) ||
      (invalid?.moves ?? false) ||
      (disabled?.moves ?? false);

  /// The rules of this look for [selector]. With [within], the states are
  /// those of an ancestor that selector finds: a box inside something
  /// pressable changes when that is hovered, pressed or chosen.
  String rules(String selector, {bool tile = false, String? within}) {
    final StringBuffer out = StringBuffer();
    void rule(String suffix, Style? style) {
      final String own = style?._own(tile: tile) ?? '';
      if (own.isNotEmpty) {
        // A list of selectors, each with the state on it.
        out.write(
          '${selector.split(',').map((String one) => suffix.split(',').map((String s) => within == null || s.isEmpty ? '$one$s' : '$within$s $one').join(',')).join(',')}{$own}',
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
    rule('[aria-current],[aria-checked=true],:checked', selected);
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
      '${tile?.rules('.fl-tile-look', tile: true) ?? ''}'
      '${check?.rules('.fl-check-look', within: '.fl-press') ?? ''}'
      '${toggle?.rules('.fl-switch-look', within: '.fl-press') ?? ''}'
      '${page?.rules('.fl-page') ?? ''}'
      '${button?.rules('.fl-button', within: '.fl-press') ?? ''}'
      '${primaryButton?.rules('.fl-button.fl-primary', within: '.fl-press') ?? ''}'
      '${secondaryButton?.rules('.fl-button.fl-secondary', within: '.fl-press') ?? ''}'
      '${dangerButton?.rules('.fl-button.fl-danger', within: '.fl-press') ?? ''}'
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
    this.mediumFrom = 600,
    this.expandedFrom = 840,
    this.motion = const Duration(milliseconds: 200),
    this.fontFamily,
    this.styles = const Styles(),
    this.texts = const Texts(),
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
  final double mediumFrom;
  final double expandedFrom;
  final Duration motion;
  final String? fontFamily;
  final Styles styles;
  final Texts texts;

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
    double? mediumFrom,
    double? expandedFrom,
    Duration? motion,
    String? fontFamily,
    Styles? styles,
    Texts? texts,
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
    mediumFrom: mediumFrom ?? this.mediumFrom,
    expandedFrom: expandedFrom ?? this.expandedFrom,
    motion: motion ?? this.motion,
    fontFamily: fontFamily ?? this.fontFamily,
    styles: styles ?? this.styles,
    texts: texts ?? this.texts,
  );

  /// How large [gap] is, in pixels, as Featherline's `Tokens.size`.
  double size(Gap gap) => unit * gap.units;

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
  final String lightRules = '${light.texts._css}${light.styles._css}';
  final String darkRules = '${dark.texts._css}${dark.styles._css}';
  return ':root{${light._variables}}'
      '@media (prefers-color-scheme:dark){:root{${dark._variables}}}'
      '$base'
      // Where the layouts of `Adaptive` and `Panes` change: the light theme's,
      // since a query cannot read a variable.
      '@container (min-width:${_num(light.mediumFrom)}px){.fl-from-medium{display:flex}.fl-until-medium{display:none}}'
      '@container (min-width:${_num(light.expandedFrom)}px){.fl-from-expanded{display:flex}.fl-until-expanded{display:none}}'
      '$lightRules'
      '${darkRules.isEmpty || darkRules == lightRules ? '' : '@media (prefers-color-scheme:dark){$darkRules}'}';
}
