// More twins: rows and grids, boxes, pictures, and the small things that
// label and report (badges, callouts, avatars, messages, progress).
part of 'twins.dart';

String _px(double value) => value == value.roundToDouble() ? '${value.round()}px' : '${value}px';

String _cross(CrossAxisAlignment align) => switch (align) {
  CrossAxisAlignment.start => 'flex-start',
  CrossAxisAlignment.end => 'flex-end',
  CrossAxisAlignment.center => 'center',
  CrossAxisAlignment.stretch => 'stretch',
};

/// Children side by side, as Featherline's `Row`.
class Row extends View {
  const Row(this.children, {this.gap = Gap.sm, this.align = CrossAxisAlignment.center, this.wrap = false});

  final List<View> children;
  final Gap gap;
  final CrossAxisAlignment align;
  final bool wrap;

  @override
  void _write(_Page page) {
    page.out.write(
      '<div class="fl-row" style="--gap:${gap.units};align-items:${_cross(align)}${wrap ? ';flex-wrap:wrap' : ''}">',
    );
    for (final View child in children) {
      child._write(page);
    }
    page.out.write('</div>');
  }
}

/// A child that takes the room left in a row or a column: the twin of the
/// `Expanded` Featherline hands on from Flutter.
class Expanded extends View {
  const Expanded({this.flex = 1, required this.child});

  final int flex;
  final View child;

  @override
  void _write(_Page page) {
    page.out.write('<div class="fl-expanded" style="flex:$flex 1 0">');
    child._write(page);
    page.out.write('</div>');
  }
}

/// Room that pushes what is on either side of it apart.
class Spacer extends View {
  const Spacer({this.flex = 1});

  final int flex;

  @override
  void _write(_Page page) => page.out.write('<div style="flex:$flex 1 0"></div>');
}

/// A fixed amount of room, or a child held to a size.
class SizedBox extends View {
  const SizedBox({this.width, this.height, this.child});

  final double? width;
  final double? height;
  final View? child;

  @override
  void _write(_Page page) {
    page.out.write(
      '<div style="flex:none${width == null ? '' : ';width:${_px(width!)}'}${height == null ? '' : ';height:${_px(height!)}'}">',
    );
    child?._write(page);
    page.out.write('</div>');
  }
}

/// As many equal columns as fit, as Featherline's `Grid`.
class Grid extends View {
  const Grid(this.children, {this.minItemWidth = 160, this.gap = Gap.md, this.fill = false});

  final List<View> children;
  final double minItemWidth;
  final Gap gap;

  /// Whether a few children share the whole width, with no column left
  /// empty beside them.
  final bool fill;

  @override
  void _write(_Page page) {
    page.out.write(
      '<div class="fl-grid" style="--gap:${gap.units};'
      'grid-template-columns:repeat(${fill ? 'auto-fit' : 'auto-fill'},minmax(min(100%,${_px(minItemWidth)}),1fr))">',
    );
    for (final View child in children) {
      child._write(page);
    }
    page.out.write('</div>');
  }
}

/// What a box is filled with.
enum BoxFill { none, surface, background, primary }

/// A filled, rounded container, as Featherline's `Box`.
class Box extends View {
  const Box(
    this.children, {
    this.fill = BoxFill.surface,
    this.outlined = false,
    this.padding = Gap.md,
    this.gap = Gap.sm,
    this.style,
    this.press = const Press(),
    this.center = false,
  });

  final List<View> children;
  final BoxFill fill;
  final bool outlined;
  final Gap padding;
  final Gap gap;
  final Style? style;

  /// The states of what this box is inside, as a `Pressable` hands them
  /// on: the box's look then follows that element's hover, press and focus.
  final Press press;
  final bool center;

  @override
  void _write(_Page page) {
    page.out.write(
      '<div class="fl-box fl-box-${fill.name}${outlined ? ' fl-outlined' : ''}${center ? ' fl-center' : ''}'
      '${page.look(style, within: press._within ? '.fl-press' : null)}" style="--pad:${padding.units};--gap:${gap.units}">',
    );
    for (final View child in children) {
      child._write(page);
    }
    page.out.write('</div>');
  }
}

/// How a picture fills its room: the twin of Flutter's `BoxFit`.
enum BoxFit { fill, contain, cover, fitWidth, fitHeight, none, scaleDown }

/// A picture, as Featherline's `Image`: [label] is what it shows, for
/// those who cannot see it.
class Image extends View {
  const Image(
    this.source, {
    required this.label,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.rounded = true,
    this.radius,
    this.placeholder = true,
  });

  /// Whether something stands in if the picture never comes. False hides
  /// it then, so that what is under it shows.
  final bool placeholder;

  final String source;
  final String? label;
  final double? width;
  final double? height;
  final BoxFit fit;
  final bool rounded;
  final double? radius;

  @override
  void _write(_Page page) {
    final String how = switch (fit) {
      BoxFit.fill => 'fill',
      BoxFit.contain || BoxFit.fitWidth || BoxFit.fitHeight => 'contain',
      BoxFit.cover => 'cover',
      BoxFit.none => 'none',
      BoxFit.scaleDown => 'scale-down',
    };
    final String round = !rounded ? '0' : (radius == null ? 'var(--radius)' : _px(radius!));
    page.out.write(
      '<img class="fl-image" src="${_a(source)}" alt="${_a(label ?? '')}" loading="lazy"${placeholder ? '' : ' onerror="this.style.display=\'none\'"'}'
      '${label == null ? ' role="presentation"' : ''}'
      ' style="object-fit:$how;border-radius:$round'
      '${width == null ? '' : ';width:${_px(width!)}'}${height == null ? '' : ';height:${_px(height!)}'}">',
    );
  }
}

/// What a badge or a callout is about.
enum Tone { neutral, primary, danger, success, warning }

/// A heading that opens to show what is under it, as Featherline's
/// `Accordion`. With [open], a state says whether it is open and follows
/// the reader; without, it starts as [startOpen] says and is the reader's.
class Accordion extends View {
  const Accordion(this.title, this.children, {this.subtitle, this.open, this.startOpen = false, this.style});

  final String title;
  final List<View> children;
  final String? subtitle;
  final core.Cell<bool>? open;
  final bool startOpen;
  final Style? style;

  @override
  void _write(_Page page) {
    final core.Cell<bool>? open = this.open;
    String bound = '';
    if (open != null) {
      bound = ' data-open="${page.checks.length}"';
      page.checks.add(open.set);
    }
    page.out.write(
      '<details class="fl-accordion${page.look(style)}"${(open?.call() ?? startOpen) ? ' open' : ''}$bound>'
      '<summary><span class="fl-accordion-title">${_e(title)}</span>'
      '${subtitle == null ? '' : '<span class="fl-tile-subtitle">${_e(subtitle!)}</span>'}</summary>'
      '<div class="fl-column" style="--gap:2">',
    );
    for (final View child in children) {
      child._write(page);
    }
    page.out.write('</div></details>');
  }
}

/// Content chosen by the width there is, as Featherline's `Adaptive`:
/// [medium] and [expanded] from the widths the theme gives (600 and 840
/// unless it says). A page is written before
/// anyone knows how wide its reader's window is, so every layout given is
/// written, and the browser shows the one that fits.
class Adaptive extends View {
  const Adaptive({required this.compact, this.medium, this.expanded});

  final View Function() compact;
  final View Function()? medium;
  final View Function()? expanded;

  @override
  void _write(_Page page) {
    final List<(int, View Function())> layouts = <(int, View Function())>[
      (0, compact),
      if (medium != null) (1, medium!),
      if (expanded != null) (2, expanded!),
    ];
    page.out.write('<div class="fl-adaptive">');
    for (int i = 0; i < layouts.length; i++) {
      final int from = layouts[i].$1;
      final int? until = i + 1 < layouts.length ? layouts[i + 1].$1 : null;
      page.out.write(
        '<div class="fl-layout${from == 0 ? '' : ' fl-from-${_sizes[from]}'}${until == null ? '' : ' fl-until-${_sizes[until]}'}">',
      );
      layouts[i].$2()._write(page);
      page.out.write('</div>');
    }
    page.out.write('</div>');
  }
}

/// Where in the room there is: a corner, an edge, or the middle.
enum Place {
  topLeft('flex-start', 'flex-start'),
  top('flex-start', 'center'),
  topRight('flex-start', 'flex-end'),
  left('center', 'flex-start'),
  center('center', 'center'),
  right('center', 'flex-end'),
  bottomLeft('flex-end', 'flex-start'),
  bottom('flex-end', 'center'),
  bottomRight('flex-end', 'flex-end'),
  topStart('flex-start', 'flex-start'),
  topEnd('flex-start', 'flex-end'),
  start('center', 'flex-start'),
  end('center', 'flex-end'),
  bottomStart('flex-end', 'flex-start'),
  bottomEnd('flex-end', 'flex-end');

  const Place(this._down, this._across);

  final String _down;
  final String _across;
}

/// Things on top of each other, as Featherline's `Layers`: the first child
/// gives the size, and every other lies over it, the last on top.
class Layers extends View {
  const Layers(this.children);

  final List<View> children;

  @override
  void _write(_Page page) {
    if (children.isEmpty) {
      return;
    }
    page.out.write('<div class="fl-layers">');
    final View first = children.first;
    (first is Layer ? first.child : first)._write(page);
    for (final View child in children.skip(1)) {
      final Layer layer = child is Layer ? child : Layer(child: child);
      page.out.write(
        '<div class="fl-layer${layer.fill ? ' fl-fill' : ''}" style="--inset:${layer.inset.units}'
        '${layer.fill ? '' : ';align-items:${layer.at._down};justify-content:${layer.at._across}'}">',
      );
      layer.child._write(page);
      page.out.write('</div>');
    }
    page.out.write('</div>');
  }
}

/// Where one child of a [Layers] sits over the base. Outside a [Layers] it
/// is only its [child].
class Layer extends View {
  const Layer({this.at = Place.center, this.inset = Gap.none, required this.child}) : fill = false;

  const Layer.fill({this.inset = Gap.none, required this.child}) : at = Place.center, fill = true;

  final Place at;
  final Gap inset;
  final bool fill;
  final View child;

  @override
  void _write(_Page page) => child._write(page);
}

/// How a thing is drawn at one moment of a [Motion], as Featherline's
/// `Pose`.
class Pose {
  const Pose({
    this.opacity = 1,
    this.rotate = 0,
    this.scale = 1,
    this.moveX = 0,
    this.moveY = 0,
    this.shiftX = 0,
    this.shiftY = 0,
  });

  static const Pose rest = Pose();

  final double opacity;
  final double rotate;
  final double scale;
  final double moveX;
  final double moveY;
  final double shiftX;
  final double shiftY;

  /// The pose [t] of the way from [a] to [b].
  static Pose between(Pose a, Pose b, double t) => Pose(
    opacity: a.opacity + (b.opacity - a.opacity) * t,
    rotate: a.rotate + (b.rotate - a.rotate) * t,
    scale: a.scale + (b.scale - a.scale) * t,
    moveX: a.moveX + (b.moveX - a.moveX) * t,
    moveY: a.moveY + (b.moveY - a.moveY) * t,
    shiftX: a.shiftX + (b.shiftX - a.shiftX) * t,
    shiftY: a.shiftY + (b.shiftY - a.shiftY) * t,
  );

  String _along(double share, double pixels, {bool across = false}) {
    if (share == 0) {
      return '${_num(pixels)}px';
    }
    final String part = across ? 'calc(${_num(share * 100)}%*var(--dir,1))' : '${_num(share * 100)}%';
    return pixels == 0 ? part : 'calc($part + ${_num(pixels)}px)';
  }

  String get _css =>
      'opacity:${_num(opacity)};translate:${_along(shiftX, moveX, across: true)} ${_along(shiftY, moveY)};rotate:${_num(rotate)}deg;scale:${_num(scale)}';
}

/// How a [Motion] gathers and loses speed between one pose and the next.
enum Ease {
  enter('ease-out'),
  exit('ease-in'),
  smooth('ease-in-out'),
  steady('linear'),
  spring('cubic-bezier(.175,.885,.32,1.275)');

  const Ease(this._css);

  final String _css;

  /// How far along a stretch is at [t] of its time, as the browser would
  /// have it: for a pose written where it stands, with nothing running.
  double _at(double t) => switch (this) {
    Ease.steady => t,
    Ease.enter => 1 - (1 - t) * (1 - t),
    Ease.exit => t * t,
    Ease.smooth => t < 0.5 ? 2 * t * t : 1 - 2 * (1 - t) * (1 - t),
    Ease.spring => 1 + 2.70158 * (t - 1) * (t - 1) * (t - 1) + 1.70158 * (t - 1) * (t - 1),
  };
}

/// What a [Motion] keeps pace with in place of time, as Featherline's
/// `Follow`: the browser's own scroll-driven animation, with no script.
class Follow {
  const Follow.scroll({this.from = 0, this.over = 240}) : entering = false;
  const Follow.entering() : entering = true, from = 0, over = 0;

  final double from;
  final double over;
  final bool entering;
}

/// Movement of your own, as Featherline's `Motion`: the poses become
/// keyframes, and the browser runs them, with no script.
class Motion extends View {
  const Motion({
    required this.child,
    this.from,
    this.steps,
    this.duration,
    this.delay = Duration.zero,
    this.ease,
    this.repeat = false,
    this.play,
    this.follow,
    this.at,
  });

  final View child;
  final Pose? from;
  final List<Pose>? steps;
  final Duration? duration;
  final Duration delay;
  final Ease? ease;
  final bool repeat;
  final Object? play;
  final Follow? follow;
  final double? at;

  List<Pose> get poses => <Pose>[
    ?from,
    ...(steps ?? const <Pose>[Pose.rest]),
  ];

  @override
  void _write(_Page page) {
    final List<Pose> poses = this.poses;
    if (poses.length < 2) {
      // One pose is no movement: only how it is drawn.
      page.out.write('<div class="fl-motion" style="${poses.single._css}">');
      child._write(page);
      page.out.write('</div>');
      return;
    }
    final double? at = this.at;
    if (at != null) {
      // It stands where it is told: the pose is written as it is there,
      // and written again when the number changes.
      final Ease ease = this.ease ?? Ease.steady;
      final double along = at.clamp(0, 1) * (poses.length - 1);
      final int stretch = math.min(along.floor(), poses.length - 2);
      final Pose pose = Pose.between(poses[stretch], poses[stretch + 1], ease._at(along - stretch));
      page.out.write('<div class="fl-motion" style="${pose._css}">');
      child._write(page);
      page.out.write('</div>');
      return;
    }
    final StringBuffer frames = StringBuffer();
    for (int i = 0; i < poses.length; i++) {
      frames.write('${_num(i * 100 / (poses.length - 1))}%{${poses[i]._css}}');
    }
    final Follow? follow = this.follow;
    if (follow != null) {
      // The browser moves it as the page is scrolled. In one that cannot
      // (no scroll-driven animations yet) a live page's script does it
      // (flScrub): the same keyframes, a second long and paused, and set to
      // where the scroll is. With no script there it is at rest, as it is.
      final String pace = follow.entering
          ? 'animation-timeline:view();animation-range:entry 0% entry 100%'
          : 'animation-timeline:scroll(nearest);animation-range:${_num(follow.from)}px ${_num(follow.from + follow.over)}px';
      final String name = page.motion(
        '@keyframes \u0002{$frames}'
        '@supports (animation-timeline:scroll()){.\u0002{animation:\u0002 ${(this.ease ?? Ease.steady)._css} both;$pace}}'
        'html.fl-scrub .\u0002{animation:\u0002 1s ${(this.ease ?? Ease.steady)._css} both paused;animation-timeline:auto}'
        // With reduced motion, what follows its way into sight is simply there.
        '${follow.entering ? '@media (prefers-reduced-motion:reduce){.\u0002{animation:none;${poses.last._css}}}' : ''}',
      );
      final String led = follow.entering ? 'e' : '${_num(follow.from)},${_num(follow.over)}';
      page.out.write('<div class="fl-motion $name" data-follow="$led">');
      child._write(page);
      page.out.write('</div>');
      return;
    }
    final Ease ease = this.ease ?? Ease.enter;
    final String time = duration == null ? 'calc(var(--motion)*2)' : '${duration!.inMilliseconds}ms';
    final String name = page.motion(
      '@keyframes \u0002{$frames}'
      '.\u0002{animation:\u0002 $time ${ease._css} ${delay.inMilliseconds}ms ${repeat ? 'infinite' : '1'} both}'
      // With reduced motion: simply there, in its last pose, or its first for one that repeats.
      '@media (prefers-reduced-motion:reduce){.\u0002{${(repeat ? poses.first : poses.last)._css}}}',
    );
    // A change of what it plays for makes it another element, so it runs again.
    page.out.write('<div class="fl-motion $name"${play == null ? '' : ' data-key="play-$name-${_a('$play')}"'}>');
    child._write(page);
    page.out.write('</div>');
  }
}

/// What Featherline's components are: the twin of Flutter's `Widget`, so
/// that a component of the app's own reads the same on both sides.
typedef Widget = View;

/// Where something is built. A page has nothing to ask it; it is here so
/// that code written for the app compiles.
class BuildContext {
  const BuildContext._();
}

/// A component of the app's own, as Featherline's `Component`: what
/// [build] returns, made from other components.
///
/// ```dart
/// class Stat extends Component {
///   const Stat(this.value, this.label);
///   final String value;
///   final String label;
///
///   @override
///   Widget build() => Box([Text(value, kind: TextKind.heading), Text(label, kind: TextKind.caption)]);
/// }
/// ```
///
/// The same class is a widget in the app and a part of the page here.
abstract class Component extends View {
  const Component({Object? key});

  /// Describes the component.
  View build();

  @override
  void _write(_Page page) {
    // What this component keeps is its own: told apart from its neighbours'
    // by where it comes in the page.
    final String outer = _keepScope;
    _keepScope = '$outer/${page.components++}';
    try {
      build()._write(page);
    } finally {
      _keepScope = outer;
    }
  }
}

/// Whether something is pressed, focused, hovered and so on, as
/// Featherline's `Press`. On a page the browser knows these, and the
/// stylesheet follows them; a `Pressable` hands one on so that a `Box`
/// inside can say whose states its look follows.
class Press {
  const Press({
    this.pressed = false,
    this.focused = false,
    this.hovered = false,
    this.enabled = true,
    this.selected = false,
    this.invalid = false,
  }) : _within = false;

  const Press._within({this.enabled = true, this.selected = false})
    : pressed = false,
      focused = false,
      hovered = false,
      invalid = false,
      _within = true;

  final bool pressed;
  final bool focused;
  final bool hovered;
  final bool enabled;
  final bool selected;
  final bool invalid;
  final bool _within;
}

/// Anything that can be pressed, as Featherline's `Pressable`: what
/// [builder] makes becomes a button, or a link when [onTap] is a screen's
/// `go`. Hover, press, focus and [selected] are the browser's own, and a
/// `Box` given the [Press] follows them with its `Style`.
class Pressable extends View {
  const Pressable({required this.onTap, required this.builder, this.label, this.selected, this.checked, this.toggled});

  final void Function()? onTap;
  final View Function(BuildContext context, Press press) builder;
  final String? label;
  final bool? selected;

  /// Whether it is ticked, for a tick box of the app's own.
  final bool? checked;

  /// Whether it is on, for a switch of the app's own.
  final bool? toggled;

  @override
  void _write(_Page page) {
    // A tick box or a switch is one to the browser too, and not also a button.
    final String kind = checked != null
        ? ' role="checkbox" aria-checked="$checked"'
        : (toggled != null ? ' role="switch" aria-checked="$toggled"' : '');
    page.out.write(
      '<a class="fl-press"$kind ${onTap == null ? '${kind.isEmpty ? 'role="button" ' : ''}aria-disabled="true"' : page.tap(onTap!, role: kind.isEmpty)}'
      '${label == null ? '' : ' aria-label="${_a(label!)}"'}'
      '${selected ?? false ? ' aria-current="true"' : ''}>',
    );
    builder(
      const BuildContext._(),
      Press._within(enabled: onTap != null, selected: selected ?? checked ?? toggled ?? false),
    )._write(page);
    page.out.write('</a>');
  }
}

/// Something to call, with nothing to say: the twin of Flutter's name.
typedef VoidCallback = void Function();

/// Something to call with a new value: the twin of Flutter's name.
typedef ValueChanged<T> = void Function(T value);

/// A child drawn with a `Style` and nothing else, as Featherline's
/// `Styled`: no padding, fill or look from the theme.
class Styled extends View {
  const Styled({
    this.base,
    this.slots = const <StyleSlot>[],
    this.style,
    this.press = const Press(),
    this.center = false,
    this.fit = false,
    this.child,
  });

  /// The component's own look, under the theme's.
  final Style? base;

  /// Which of the theme's looks it takes.
  final List<StyleSlot> slots;

  /// The look for this one use, over everything else.
  final Style? style;
  final Press press;
  final bool center;

  /// Whether what is inside is drawn smaller to fit the room there is. The
  /// page's script measures it; on a page with no script but this one's.
  final bool fit;
  final View? child;

  @override
  void _write(_Page page) {
    final String? within = press._within ? '.fl-press' : null;
    // A look that is drawn wider than its content: side padding given later undoes that.
    final bool bleeds = base?.bleed != null || style?.bleed != null;
    page.out.write(
      '<div class="fl-styled${center ? ' fl-center' : ''}${fit ? ' fl-fit' : ''}${slots.map((StyleSlot slot) => ' ${slot._name}').join()}'
      '${page.base(base, within: within, tile: bleeds)}${page.look(style, within: within, tile: bleeds)}"'
      // Chosen, where nothing pressable says so for it.
      '${!press._within && press.selected ? ' aria-current="true"' : ''}>',
    );
    // What is shrunk is one piece, whatever is inside.
    if (fit) {
      page.out.write('<div class="fl-fit-in">');
    }
    child?._write(page);
    page.out.write(fit ? '</div></div>' : '</div>');
  }
}

/// What something is, for those who do not see it, as Featherline's
/// `Meaning`.
class Meaning extends View {
  const Meaning({
    this.label,
    this.value,
    this.selected = false,
    this.image = false,
    this.live = false,
    this.hidden = false,
    this.onRaise,
    this.onLower,
    this.raised,
    this.lowered,
    this.tip,
    this.group = false,
    required this.child,
  });

  final String? label;
  final String? value;

  /// What raises and lowers the value: with either, it is a number the
  /// reader steps with the arrow keys.
  final void Function()? onRaise;
  final void Function()? onLower;

  /// What the value would become: a page has no way to say it.
  final String? raised;
  final String? lowered;

  /// A few words that help, said after the name of what is inside.
  final String? tip;

  /// Whether [label] names a group whose parts are still said.
  final bool group;
  final bool selected;
  final bool image;
  final bool live;
  final bool hidden;
  final View child;

  @override
  void _write(_Page page) {
    if (!hidden &&
        label == null &&
        value == null &&
        !image &&
        !live &&
        !selected &&
        onRaise == null &&
        onLower == null &&
        tip == null) {
      child._write(page);
      return;
    }
    if (!hidden && (group || tip != null)) {
      // A group with a name, or one with a few words that help: what is
      // inside is still said.
      page.out.write(
        '<div class="fl-meaning" role="group"${label == null ? '' : ' aria-label="${_a(label!)}"'}'
        '${tip == null ? '' : ' aria-description="${_a(tip!)}"'}>',
      );
      child._write(page);
      page.out.write('</div>');
      return;
    }
    if (!hidden && (onRaise != null || onLower != null)) {
      // A number to step: the keyboard's arrows raise and lower it.
      page.out.write(
        '<div class="fl-meaning fl-adjust" role="spinbutton" tabindex="0"'
        '${label == null ? '' : ' aria-label="${_a(label!)}"'}${value == null ? '' : ' aria-valuetext="${_a(value!)}"'}'
        '${onRaise == null ? '' : ' data-raise="${page.taps.length}"'}',
      );
      if (onRaise != null) {
        page.taps.add(onRaise!);
      }
      page.out.write('${onLower == null ? '' : ' data-lower="${page.taps.length}"'}>');
      if (onLower != null) {
        page.taps.add(onLower!);
      }
      child._write(page);
      page.out.write('</div>');
      return;
    }
    // Words said in place of what is inside: the role of a picture does
    // that, since what is inside a picture is not read out.
    // With an amount, it is something that progresses.
    final String role = value != null
        ? ' role="progressbar" aria-valuetext="${_a(value!)}"'
        : (image || label != null ? ' role="img"' : '');
    page.out.write(
      '<div class="fl-meaning"${hidden ? ' aria-hidden="true"' : role}'
      '${label == null || hidden ? '' : ' aria-label="${_a(label!)}"'}'
      '${live && !hidden ? ' aria-live="polite"' : ''}${selected && !hidden ? ' aria-current="true"' : ''}>',
    );
    child._write(page);
    page.out.write('</div>');
  }
}

/// Featherline's own words, as its `FeatherlineStrings`: what a page
/// says that the app did not write, such as "Try again". A page is written
/// in the site's language (`SiteInfo.language`), in the languages the app
/// has them in; in another language these words are English.
class FeatherlineStrings {
  const FeatherlineStrings({
    required this.back,
    required this.tryAgain,
    required this.loading,
    required this.somethingWentWrong,
    required this.nothingHere,
    required this.couldNotLoadMore,
    required this.refresh,
    required this.nothingSelected,
    required this.cancel,
    required this.ok,
    required this.close,
    this.cut = 'Cut',
    this.copy = 'Copy',
    this.paste = 'Paste',
    this.selectAll = 'Select all',
    this.previousMonth = 'Previous month',
    this.nextMonth = 'Next month',
    this.clear = 'Clear',
    this.previous = 'Previous',
    this.next = 'Next',
    this.hour = 'Hour',
    this.minute = 'Minute',
    this.search = 'Search',
    this.ascending = 'Ascending',
    this.descending = 'Descending',
    this.nothingFoundSoFar = 'Nothing found so far',
    this.searchFurther = 'Search further',
    this.moveUp = 'Move up',
    this.moveDown = 'Move down',
  });

  final String back;
  final String tryAgain;
  final String loading;
  final String somethingWentWrong;
  final String nothingHere;
  final String couldNotLoadMore;
  final String refresh;
  final String nothingSelected;
  final String cancel;
  final String ok;
  final String close;
  final String cut;
  final String copy;
  final String paste;
  final String selectAll;
  final String previousMonth;
  final String nextMonth;
  final String clear;
  final String previous;
  final String next;
  final String hour;
  final String minute;
  final String search;
  final String ascending;
  final String descending;
  final String nothingFoundSoFar;
  final String searchFurther;
  final String moveUp;
  final String moveDown;

  /// The words in English, as the app's.
  static const FeatherlineStrings en = FeatherlineStrings(
    back: 'Back',
    tryAgain: 'Try again',
    loading: 'Loading',
    somethingWentWrong: 'Something went wrong',
    nothingHere: 'Nothing here yet',
    couldNotLoadMore: 'Could not load more',
    refresh: 'Refresh',
    nothingSelected: 'Nothing selected',
    cancel: 'Cancel',
    ok: 'OK',
    close: 'Close',
  );

  /// The words in Spanish, as the app's.
  static const FeatherlineStrings es = FeatherlineStrings(
    back: 'Atrás',
    tryAgain: 'Reintentar',
    loading: 'Cargando',
    somethingWentWrong: 'Algo salió mal',
    nothingHere: 'Aún no hay nada',
    couldNotLoadMore: 'No se pudo cargar más',
    refresh: 'Actualizar',
    nothingSelected: 'Nada seleccionado',
    cancel: 'Cancelar',
    ok: 'Aceptar',
    close: 'Cerrar',
    cut: 'Cortar',
    copy: 'Copiar',
    paste: 'Pegar',
    selectAll: 'Seleccionar todo',
    previousMonth: 'Mes anterior',
    nextMonth: 'Mes siguiente',
    clear: 'Borrar',
    previous: 'Anterior',
    next: 'Siguiente',
    hour: 'Hora',
    minute: 'Minuto',
    search: 'Buscar',
    ascending: 'Ascendente',
    descending: 'Descendente',
    nothingFoundSoFar: 'Nada encontrado hasta ahora',
    searchFurther: 'Seguir buscando',
    moveUp: 'Subir',
    moveDown: 'Bajar',
  );

  /// The words in French.
  static const FeatherlineStrings fr = FeatherlineStrings(
    back: 'Retour',
    tryAgain: 'Réessayer',
    loading: 'Chargement',
    somethingWentWrong: 'Une erreur est survenue',
    nothingHere: 'Rien pour le moment',
    couldNotLoadMore: 'Impossible de charger la suite',
    refresh: 'Actualiser',
    nothingSelected: 'Aucune sélection',
    cancel: 'Annuler',
    ok: 'OK',
    close: 'Fermer',
    cut: 'Couper',
    copy: 'Copier',
    paste: 'Coller',
    selectAll: 'Tout sélectionner',
    previousMonth: 'Mois précédent',
    nextMonth: 'Mois suivant',
    clear: 'Effacer',
    previous: 'Précédent',
    next: 'Suivant',
    hour: 'Heure',
    minute: 'Minute',
    search: 'Rechercher',
    ascending: 'Croissant',
    descending: 'Décroissant',
    nothingFoundSoFar: 'Rien trouvé pour le moment',
    searchFurther: 'Chercher plus loin',
    moveUp: 'Monter',
    moveDown: 'Descendre',
  );

  /// The words in German.
  static const FeatherlineStrings de = FeatherlineStrings(
    back: 'Zurück',
    tryAgain: 'Erneut versuchen',
    loading: 'Wird geladen',
    somethingWentWrong: 'Etwas ist schiefgelaufen',
    nothingHere: 'Noch nichts hier',
    couldNotLoadMore: 'Weitere konnten nicht geladen werden',
    refresh: 'Aktualisieren',
    nothingSelected: 'Nichts ausgewählt',
    cancel: 'Abbrechen',
    ok: 'OK',
    close: 'Schließen',
    cut: 'Ausschneiden',
    copy: 'Kopieren',
    paste: 'Einfügen',
    selectAll: 'Alles auswählen',
    previousMonth: 'Vorheriger Monat',
    nextMonth: 'Nächster Monat',
    clear: 'Löschen',
    previous: 'Zurück',
    next: 'Weiter',
    hour: 'Stunde',
    minute: 'Minute',
    search: 'Suchen',
    ascending: 'Aufsteigend',
    descending: 'Absteigend',
    nothingFoundSoFar: 'Bisher nichts gefunden',
    searchFurther: 'Weitersuchen',
    moveUp: 'Nach oben',
    moveDown: 'Nach unten',
  );

  /// The words in Portuguese.
  static const FeatherlineStrings pt = FeatherlineStrings(
    back: 'Voltar',
    tryAgain: 'Tentar novamente',
    loading: 'Carregando',
    somethingWentWrong: 'Algo deu errado',
    nothingHere: 'Nada aqui ainda',
    couldNotLoadMore: 'Não foi possível carregar mais',
    refresh: 'Atualizar',
    nothingSelected: 'Nada selecionado',
    cancel: 'Cancelar',
    ok: 'OK',
    close: 'Fechar',
    cut: 'Recortar',
    copy: 'Copiar',
    paste: 'Colar',
    selectAll: 'Selecionar tudo',
    previousMonth: 'Mês anterior',
    nextMonth: 'Próximo mês',
    clear: 'Limpar',
    previous: 'Anterior',
    next: 'Próximo',
    hour: 'Hora',
    minute: 'Minuto',
    search: 'Buscar',
    ascending: 'Crescente',
    descending: 'Decrescente',
    nothingFoundSoFar: 'Nada encontrado até agora',
    searchFurther: 'Continuar buscando',
    moveUp: 'Mover para cima',
    moveDown: 'Mover para baixo',
  );

  /// The words in Italian.
  static const FeatherlineStrings it = FeatherlineStrings(
    back: 'Indietro',
    tryAgain: 'Riprova',
    loading: 'Caricamento',
    somethingWentWrong: 'Qualcosa è andato storto',
    nothingHere: 'Ancora niente qui',
    couldNotLoadMore: 'Impossibile caricare altro',
    refresh: 'Aggiorna',
    nothingSelected: 'Nessuna selezione',
    cancel: 'Annulla',
    ok: 'OK',
    close: 'Chiudi',
    cut: 'Taglia',
    copy: 'Copia',
    paste: 'Incolla',
    selectAll: 'Seleziona tutto',
    previousMonth: 'Mese precedente',
    nextMonth: 'Mese successivo',
    clear: 'Cancella',
    previous: 'Precedente',
    next: 'Successivo',
    hour: 'Ora',
    minute: 'Minuto',
    search: 'Cerca',
    ascending: 'Crescente',
    descending: 'Decrescente',
    nothingFoundSoFar: 'Nessun risultato finora',
    searchFurther: 'Continua a cercare',
    moveUp: 'Sposta su',
    moveDown: 'Sposta giù',
  );

  /// The built-in languages.
  static const Map<String, FeatherlineStrings> builtIn = <String, FeatherlineStrings>{
    'en': en,
    'es': es,
    'fr': fr,
    'de': de,
    'pt': pt,
    'it': it,
  };
}

/// Featherline's own words in the language in effect, for a component that
/// says what a built-in one says: `strings.loading`.
FeatherlineStrings get strings {
  final String tag = core.currentLocale().replaceAll('_', '-').toLowerCase();
  return FeatherlineStrings.builtIn[tag] ?? FeatherlineStrings.builtIn[tag.split('-').first] ?? FeatherlineStrings.en;
}

/// What only a page says, by language: the app has no such words, since
/// there it shows a spinner or scrolls.
const Map<String, ({String showMore, String couldNotLoad, String empty, String tabs, String move, String of})>
_pageWordsBy = <String, ({String showMore, String couldNotLoad, String empty, String tabs, String move, String of})>{
  'en': (
    showMore: 'Show more',
    couldNotLoad: 'Could not load this.',
    empty: 'Nothing here.',
    tabs: 'Tabs',
    move: 'Move: drag, or use the up and down arrow keys',
    of: 'of',
  ),
  'es': (
    showMore: 'Mostrar más',
    couldNotLoad: 'No se pudo cargar.',
    empty: 'No hay nada.',
    tabs: 'Secciones',
    move: 'Mover: arrastra, o usa las flechas arriba y abajo',
    of: 'de',
  ),
  'fr': (
    showMore: 'Afficher plus',
    couldNotLoad: 'Chargement impossible.',
    empty: 'Rien ici.',
    tabs: 'Sections',
    move: 'Déplacer : faites glisser, ou utilisez les flèches haut et bas',
    of: 'sur',
  ),
  'de': (
    showMore: 'Mehr anzeigen',
    couldNotLoad: 'Konnte nicht geladen werden.',
    empty: 'Nichts hier.',
    tabs: 'Bereiche',
    move: 'Verschieben: ziehen oder die Pfeiltasten nach oben und unten verwenden',
    of: 'von',
  ),
  'pt': (
    showMore: 'Mostrar mais',
    couldNotLoad: 'Não foi possível carregar.',
    empty: 'Nada aqui.',
    tabs: 'Seções',
    move: 'Mover: arraste, ou use as setas para cima e para baixo',
    of: 'de',
  ),
  'it': (
    showMore: 'Mostra altro',
    couldNotLoad: 'Impossibile caricare.',
    empty: 'Niente qui.',
    tabs: 'Sezioni',
    move: 'Sposta: trascina, oppure usa le frecce su e giù',
    of: 'di',
  ),
};

/// What only a page says, in the language in effect.
({String showMore, String couldNotLoad, String empty, String tabs, String move, String of}) get _pageWords {
  final String tag = core.currentLocale().replaceAll('_', '-').toLowerCase();
  return _pageWordsBy[tag] ?? _pageWordsBy[tag.split('-').first] ?? _pageWordsBy['en']!;
}

const List<String> _sizes = <String>['compact', 'medium', 'expanded'];

/// Which of two panes is shown when there is room for one.
enum PanesShow { start, end }

/// Two panes side by side where there is room, as Featherline's `Panes`.
/// A page is written before the window's width is known, so both layouts
/// are written and the browser shows the one that fits. A page knows
/// nothing of a fold yet: on a phone that folds it goes by width.
class Panes extends View {
  const Panes({
    required this.start,
    required this.end,
    this.show = PanesShow.start,
    this.startShare = 0.4,
    this.gap = Gap.md,
  });

  final View Function() start;
  final View Function() end;
  final PanesShow show;
  final double startShare;
  final Gap gap;

  @override
  void _write(_Page page) {
    page.out.write('<div class="fl-panes"><div class="fl-layout fl-until-expanded">');
    (show == PanesShow.start ? start : end)()._write(page);
    page.out.write('</div><div class="fl-layout fl-from-expanded" style="--gap:${gap.units}">');
    page.out.write('<div style="flex:${(startShare * 1000).round()} 1 0">');
    start()._write(page);
    page.out.write('</div><div style="flex:${((1 - startShare) * 1000).round()} 1 0">');
    end()._write(page);
    page.out.write('</div></div></div>');
  }
}

/// A place in the theme's `Styles`, as Featherline's `StyleSlot`: on a
/// page, the class the theme's rules for it are written for.
enum StyleSlot {
  button('fl-button'),
  primaryButton('fl-primary'),
  secondaryButton('fl-secondary'),
  dangerButton('fl-danger'),
  input('fl-field-look'),
  box('fl-box'),
  tile('fl-tile-look'),
  check('fl-check-look'),
  toggle('fl-switch-look'),
  page('fl-page-look');

  const StyleSlot(this._name);

  final String _name;
}

String _keepScope = '';
String _keepAt = '';
final Map<String, Object?> _keptThings = <String, Object?>{};
Tokens _siteTokens = Tokens.light;

/// Something a screen or a component makes once and gets back each time
/// it is written, as Featherline's `keep`: state of its own.
///
/// On a page it lasts as long as the page is open. It is told apart by the
/// page's address, by where the component comes in the page, and by [name].
T keep<T>(String name, T Function() create) {
  final String key = '$_keepAt|$_keepScope|$name';
  final Object? existing = _keptThings[key];
  if (existing is T && _keptThings.containsKey(key)) {
    return existing;
  }
  final T made = create();
  _keptThings[key] = made;
  return made;
}

/// The theme, as Featherline's `tokens`. A page is written once for light
/// and dark together, so its colours are written as the theme's own names
/// (`var(--primary)`), which the browser reads for the scheme it shows:
/// a colour from here is right in light and in dark. Its number
/// (`Color.value`) is the light theme's.
Tokens get tokens {
  final Tokens site = _siteTokens;
  if (!identical(site, _namedFrom)) {
    _namedFrom = site;
    _named = site.copyWith(
      background: _ThemeColor(site.background.value, 'background'),
      surface: _ThemeColor(site.surface.value, 'surface'),
      text: _ThemeColor(site.text.value, 'text'),
      muted: _ThemeColor(site.muted.value, 'muted'),
      primary: _ThemeColor(site.primary.value, 'primary'),
      onPrimary: _ThemeColor(site.onPrimary.value, 'on-primary'),
      danger: _ThemeColor(site.danger.value, 'danger'),
      border: _ThemeColor(site.border.value, 'border'),
      success: _ThemeColor(site.success.value, 'success'),
      warning: _ThemeColor(site.warning.value, 'warning'),
    );
  }
  return _named!;
}

Tokens? _namedFrom;
Tokens? _named;

/// One of the theme's colours, written by its name so that it follows
/// light and dark.
class _ThemeColor extends Color {
  const _ThemeColor(super.value, this.name);

  final String name;

  @override
  String get css => 'var(--$name)';
}

/// A marker Featherline gives what takes the room that is left in a
/// column. A page scrolls as a whole, so here it says nothing.
abstract class Fills {}

/// Children one under another, as Featherline's `Scroll`. A page scrolls
/// by itself, so this is a column; [onRefresh] has nothing to pull. With
/// [center] the children sit in the middle of the room there is.
class Scroll extends View implements Fills {
  const Scroll(this.children, {this.gap = Gap.md, this.onRefresh, this.center = false, this.fit = false});

  final List<View> children;
  final Gap gap;
  final Future<void> Function()? onRefresh;
  final bool center;

  /// Whether it is as tall as what it holds, and scrolls where that is
  /// more than the room.
  final bool fit;

  @override
  void _write(_Page page) {
    page.out.write(
      '<div class="fl-column${center ? ' fl-scroll-center' : ''}${fit ? ' fl-scroll-fit' : ''}" style="--gap:${gap.units}">',
    );
    for (final View child in children) {
      child._write(page);
    }
    page.out.write('</div>');
  }
}

/// Which glyph of which font: the twin of Flutter's `IconData`.
class IconData {
  const IconData(this.codePoint, {this.fontFamily, this.fontPackage, this.matchTextDirection = false});

  final int codePoint;
  final String? fontFamily;
  final String? fontPackage;
  final bool matchTextDirection;

  /// The family as a page names it: as Flutter does for a font from a
  /// package. Give a `SiteFont` this family so the page has the font.
  String? get family =>
      fontFamily == null ? null : (fontPackage == null ? fontFamily : 'packages/$fontPackage/$fontFamily');
}

/// An icon from a font, as Featherline's `Icon`. The page needs the font:
/// name it in the site's `SiteInfo.fonts`.
class Icon extends View {
  const Icon(this.icon, {this.label, this.size = 24, this.color});

  final IconData icon;
  final String? label;
  final double size;
  final Color? color;

  @override
  void _write(_Page page) {
    final String? family = icon.family;
    page.out.write(
      '<span class="fl-icon"${label == null ? ' aria-hidden="true"' : ' role="img" aria-label="${_a(label!)}"'}'
      ' style="font-size:${_px(size)};width:${_px(size)};height:${_px(size)}'
      '${family == null ? '' : ';font-family:${_a(jsonEncode(family))}'}'
      '${color == null ? '' : ';color:${color!.css}'}">&#x${icon.codePoint.toRadixString(16)};</span>',
    );
  }
}

/// How a question is put to the reader, a notice shown and a passing word
/// said. Nothing until the page is live: `runLive` gives the browser's.
Future<bool> Function(String title, String? detail, String action, String? cancel, bool danger)? _asker;
Future<bool> Function(String text, String? action, Duration duration)? _toaster;

/// Gives the twins the browser's way of asking and telling. For `runLive`.
void useDialogs({
  required Future<bool> Function(String title, String? detail, String action, String? cancel, bool danger) ask,
  required Future<bool> Function(String text, String? action, Duration duration) toast,
  void Function(String address)? go,
}) {
  _asker = ask;
  _toaster = toast;
  _goer = go;
}

/// Asks the reader to agree to something, as Featherline's `confirm`:
/// true if they do. On a page that is not live, nobody is asked and the
/// answer is no.
Future<bool> confirm(String title, {String? detail, String? action, bool danger = false}) =>
    _asker?.call(title, detail, action ?? strings.ok, strings.cancel, danger) ?? Future<bool>.value(false);

/// Tells the reader something they have to see, as Featherline's `alert`.
Future<void> alert(String title, {String? detail}) async {
  await _asker?.call(title, detail, strings.ok, null, false);
}

/// Says something in passing, as Featherline's `toast`: it goes by itself,
/// and [action] is one thing the reader may do about it meanwhile.
void toast(String text, {String? action, VoidCallback? onAction, Duration duration = const Duration(seconds: 4)}) {
  final Future<bool>? shown = _toaster?.call(text, action, duration);
  if (shown != null && onAction != null) {
    shown.then((bool acted) {
      if (acted) {
        onAction();
      }
    });
  }
}

/// A sheet that is open: what it shows, and who waits for its answer.
class _OpenSheet {
  _OpenSheet(this.content, this.answer, this.look);

  /// The classes of its dialog: a sheet, or a drawer at the side.
  final String look;
  final View Function() content;
  final void Function(Object? result) answer;
}

final List<_OpenSheet> _sheets = <_OpenSheet>[];

/// Counts the sheets opened and closed, so that a live page is written
/// again when one is.
final core.Cell<int> _sheetsChanged = core.state(0);

/// A panel over the page, as Featherline's `sheet`: [content] in the
/// browser's own dialog, at the foot of a narrow window and in the middle
/// of a wide one. Its answer is what [close] is given; closing it with
/// Escape, or by pressing beside it, answers null. On a page that is not
/// live nothing is shown and the answer is null.
Future<T?> sheet<T>(View Function() content) => _open<T>(content, 'fl-sheet');

Future<T?> _open<T>(View Function() content, String look) {
  if (_asker == null) {
    return Future<T?>.value();
  }
  final Completer<T?> done = Completer<T?>();
  _sheets.add(_OpenSheet(content, (Object? result) => done.complete(result is T ? result : null), look));
  _sheetsChanged.set(_sheetsChanged.peek() + 1);
  return done.future;
}

/// Closes the sheet on top, as Featherline's `close`: [result] is what
/// the `sheet` that opened it answers.
void close<T extends Object?>([T? result]) {
  if (_sheets.isEmpty) {
    return;
  }
  final _OpenSheet top = _sheets.removeLast();
  _sheetsChanged.set(_sheetsChanged.peek() + 1);
  top.answer(result);
}

/// Writes the sheets that are open, each over the one before.
void _writeSheets(_Page page) {
  // Read, so that a live page follows.
  _sheetsChanged();
  for (final _OpenSheet open in _sheets) {
    page.out.write('<dialog class="${open.look}"><div class="fl-column" style="--gap:4">');
    open.content()._write(page);
    page.out.write('</div></dialog>');
  }
}

/// Which side of its anchor a floating panel opens on, as in Featherline.
enum AnchorSide { below, above, start, end }

/// How a floating panel lines up with its anchor, as in Featherline.
enum AnchorAlign { start, center, end }

/// Floats a [panel] next to [child], as Featherline's `Anchored`: over the
/// rest of the page, on the other side where there is no room on [side],
/// and inside the window. The page's script does the measuring.
///
/// While [open], the panel is in the page; a press outside it or Escape
/// calls [onClose]. `Anchored.onRest` shows its panel by the stylesheet
/// alone, when the pointer rests on [child] or the keyboard is on it, so
/// it works on a page with no script.
class Anchored extends View {
  const Anchored({
    required this.open,
    required this.panel,
    required this.child,
    this.onClose,
    this.side = AnchorSide.below,
    this.align = AnchorAlign.start,
    this.gap = Gap.xs,
    this.matchWidth = false,
    this.takesKeys = false,
  }) : onRest = false;

  const Anchored.onRest({
    required this.panel,
    required this.child,
    this.side = AnchorSide.above,
    this.align = AnchorAlign.center,
    this.gap = Gap.xs,
  }) : open = false,
       onClose = null,
       matchWidth = false,
       takesKeys = false,
       onRest = true;

  static const Duration wait = Duration(milliseconds: 500);
  static const Duration stay = Duration(milliseconds: 1500);

  final bool open;
  final View Function() panel;
  final View child;
  final void Function()? onClose;
  final AnchorSide side;
  final AnchorAlign align;
  final Gap gap;
  final bool matchWidth;

  /// Whether the arrow keys move among what can be pressed in the panel.
  final bool takesKeys;
  final bool onRest;

  @override
  void _write(_Page page) {
    String close = '';
    if (open && onClose != null) {
      close = ' data-close="${page.taps.length}"';
      page.taps.add(onClose!);
    }
    page.out.write('<div class="fl-anchored${onRest ? ' fl-rest' : ''}${open ? ' fl-open' : ''}"$close>');
    child._write(page);
    if (open || onRest) {
      page.out.write(
        '<div class="fl-panel fl-side-${side.name} fl-align-${align.name}${matchWidth ? ' fl-match' : ''}"'
        '${onRest ? ' role="tooltip"' : ''}${takesKeys ? ' data-keys' : ''} style="--gap:${gap.units}">',
      );
      panel()._write(page);
      page.out.write('</div>');
    }
    page.out.write('</div>');
  }
}
