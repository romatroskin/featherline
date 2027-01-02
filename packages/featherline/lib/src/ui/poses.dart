import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/rendering.dart' show RenderAbstractViewport;
import 'package:flutter/scheduler.dart' show SchedulerBinding, SchedulerPhase;
import 'package:flutter/widgets.dart';

import 'screen_scroll.dart';
import 'tokens.dart';

/// How a thing is drawn at one moment of a [Motion]: how clear, how
/// turned, how large, and how far from where it sits.
///
/// ```dart
/// Pose(opacity: 0, moveY: 16)     // clear, and a little low
/// Pose(scale: 1.08)               // a touch larger
/// ```
///
/// A part left out is as the thing is at rest.
class Pose {
  /// A pose. With nothing said it is the thing at rest: [Pose.rest].
  const Pose({
    this.opacity = 1,
    this.rotate = 0,
    this.scale = 1,
    this.moveX = 0,
    this.moveY = 0,
    this.shiftX = 0,
    this.shiftY = 0,
  });

  /// The thing as it is, where it is.
  static const Pose rest = Pose();

  /// How solid it is, from 0 (clear) to 1.
  final double opacity;

  /// A turn about the middle, in degrees, clockwise.
  final double rotate;

  /// How many times its size it is drawn at.
  final double scale;

  /// How far right of its place it is drawn, in logical pixels.
  final double moveX;

  /// How far below its place it is drawn, in logical pixels.
  final double moveY;

  /// How far toward the end of a line it is drawn, as a share of its own
  /// width: 1 is its whole width.
  final double shiftX;

  /// How far below its place it is drawn, as a share of its own height.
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

  @override
  bool operator ==(Object other) =>
      other is Pose &&
      other.opacity == opacity &&
      other.rotate == rotate &&
      other.scale == scale &&
      other.moveX == moveX &&
      other.moveY == moveY &&
      other.shiftX == shiftX &&
      other.shiftY == shiftY;

  @override
  int get hashCode => Object.hash(opacity, rotate, scale, moveX, moveY, shiftX, shiftY);
}

/// How a [Motion] gathers and loses speed between one pose and the next.
enum Ease {
  /// Quick to start, gentle to arrive: for something coming in.
  enter(Curves.easeOut),

  /// Gentle to start, quick to go: for something leaving.
  exit(Curves.easeIn),

  /// Gentle at both ends: for something that goes back and forth.
  smooth(Curves.easeInOut),

  /// The same speed all the way: for something that turns without end.
  steady(Curves.linear),

  /// Past the mark and back: a little spring.
  spring(Curves.easeOutBack);

  const Ease(this.curve);

  /// This as Flutter's own kind.
  final Curve curve;
}

/// What a [Motion] keeps pace with in place of time: the scroll it is in.
///
/// ```dart
/// // Fades away over the first 200 pixels the page is scrolled.
/// Motion(steps: [Pose.rest, Pose(opacity: 0)], follow: Follow.scroll(over: 200), child: hero)
///
/// // Rises into place as it comes into sight.
/// Motion(from: Pose(opacity: 0, moveY: 24), follow: Follow.entering(), child: card)
/// ```
///
/// For a finger, or any number of the app's own, give the motion where it
/// stands with `Motion(at:)`.
class Follow {
  /// How far the scroll it is in has gone: the first pose while the scroll
  /// is at [from] logical pixels or less, the last once it has gone [over]
  /// pixels further, and in between on the way.
  ///
  /// What is on a page but not in what scrolls (an action beside the
  /// title, a bar above a list that fills the page) follows how far the
  /// page's scroll, or that list, has gone.
  const Follow.scroll({this.from = 0, this.over = 240}) : entering = false, assert(over > 0, 'Over some distance.');

  /// Its own way into sight: the first pose as its leading edge comes in
  /// at the far side of the scroll, the last once the whole of it is in,
  /// and in between on the way. With no scroll around it, it is in sight.
  const Follow.entering() : entering = true, from = 0, over = 0;

  /// Where the scroll stands at the first pose.
  final double from;

  /// How far the scroll goes between the first pose and the last, for
  /// [Follow.scroll].
  final double over;

  /// Whether it follows its own way into sight, not how far the scroll is.
  final bool entering;

  @override
  bool operator ==(Object other) =>
      other is Follow && other.from == from && other.over == over && other.entering == entering;

  @override
  int get hashCode => Object.hash(from, over, entering);
}

/// Movement of your own: a thing that comes in, pulses, floats or turns,
/// said as the poses it passes through.
///
/// ```dart
/// // Comes in from a little below, fading in.
/// Motion(from: Pose(opacity: 0, moveY: 16), child: card)
///
/// // The third of a list, a moment after the others.
/// Motion(from: Pose(opacity: 0, moveY: 16), delay: Duration(milliseconds: 120), child: card)
///
/// // Breathes without end.
/// Motion(
///   steps: [Pose.rest, Pose(scale: 1.08), Pose.rest],
///   repeat: true,
///   ease: Ease.smooth,
///   duration: Duration(seconds: 2),
///   child: Badge.dot(),
/// )
/// ```
///
/// With [from], the child moves from that pose to rest. With [steps] it
/// passes through each in turn, taking the same time between each; put
/// [from] before them, if both are given. It runs once when the child
/// first appears, and again whenever [play] changes; with [repeat] it runs
/// without end. Afterwards the child stays in the last pose.
///
/// Only how the child is drawn changes, never the room it takes, so
/// nothing around it shifts. When the device asks for reduced motion the
/// child is simply shown in its last pose, or its first for one that
/// repeats.
///
/// ## Following a scroll, a finger or a number
///
/// With [follow] no time runs: the child stands as far along its poses as
/// the scroll it is in has gone, or as it has come into sight. With [at]
/// it stands where the app says, from 0 (the first pose) to 1 (the last):
/// give it the number of a `Pull` and it follows the finger.
///
/// ```dart
/// // A card that turns and fades as it is dragged aside.
/// Pull(
///   axis: Axis.horizontal,
///   stops: const [0, 160],
///   builder: (double pulled) => Motion(
///     steps: [Pose.rest, Pose(moveX: 160, rotate: 8, opacity: 0)],
///     at: pulled / 160,
///     child: card,
///   ),
/// )
/// ```
///
/// [duration], [delay], [repeat] and [play] then mean nothing. Where the
/// device asks for reduced motion, a motion that follows its way into
/// sight is simply there in its last pose; one that follows how far the
/// scroll has gone, or a number, still does: it moves only as the reader
/// moves it.
///
/// For a look that changes with a state (pressed, hovered, selected), a
/// `Style` already moves by itself; for a number of your own that eases,
/// use `Animated`.
class Motion extends StatefulWidget {
  /// [child], moving through poses.
  const Motion({
    super.key,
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
  }) : assert(follow == null || at == null, 'A motion follows a scroll or stands where it is told, not both.');

  /// What moves.
  final Widget child;

  /// The pose it starts in.
  final Pose? from;

  /// The poses it passes through. Left out, it goes to rest.
  final List<Pose>? steps;

  /// How long one run takes. Left out, twice the theme's `motion`.
  final Duration? duration;

  /// How long it waits in its first pose before it sets off.
  final Duration delay;

  /// How it gathers and loses speed between one pose and the next. Left
  /// out, [Ease.enter] for a motion that runs in time, and [Ease.steady]
  /// for one that follows a scroll or a number.
  final Ease? ease;

  /// Whether it runs without end.
  final bool repeat;

  /// When this changes, it runs again from the start.
  final Object? play;

  /// What it keeps pace with in place of time: the scroll it is in.
  final Follow? follow;

  /// Where along its poses it stands, from 0 to 1, in place of time: a
  /// number of the app's own, such as how far a `Pull` has been dragged.
  final double? at;

  /// Whether something other than time moves it.
  bool get _led => follow != null || at != null;

  /// The poses in order: [from], then [steps] or rest.
  List<Pose> get poses => <Pose>[
    ?from,
    ...(steps ?? const <Pose>[Pose.rest]),
  ];

  @override
  State<Motion> createState() => _MotionState();
}

class _MotionState extends State<Motion> with SingleTickerProviderStateMixin {
  late final AnimationController _run = AnimationController(vsync: this);
  Timer? _waiting;
  bool _started = false;

  /// The scroll followed, and how far along the poses it puts the child.
  ScrollableState? _scroll;

  /// How far the screen has scrolled, for a child that is not in a scroll
  /// that moves.
  ValueNotifier<double>? _screen;
  final ValueNotifier<double> _share = ValueNotifier<double>(0);

  /// The motions that follow their way into sight. A scroll tells them
  /// when it moves; what is above them growing or shrinking moves them
  /// too, and tells nobody. So after every frame each looks where it is.
  static final Set<_MotionState> _entering = <_MotionState>{};
  static bool _looking = false;

  static void _lookAfterFrames() {
    if (_looking) {
      return;
    }
    _looking = true;
    SchedulerBinding.instance.addPersistentFrameCallback((_) {
      if (_entering.isEmpty) {
        return;
      }
      SchedulerBinding.instance.addPostFrameCallback((_) {
        for (final _MotionState one in _entering.toList(growable: false)) {
          one._followed();
        }
      });
    });
  }

  bool get _reduced => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _run.duration = widget.duration ?? TokenTheme.of(context).motion * 2;
    _attach();
    if (widget._led) {
      _settle();
    } else if (!_started) {
      _started = true;
      _start();
    } else if (_reduced) {
      _settle();
    }
  }

  @override
  void didUpdateWidget(Motion old) {
    super.didUpdateWidget(old);
    _run.duration = widget.duration ?? TokenTheme.of(context).motion * 2;
    if (widget.follow != old.follow) {
      _attach();
    }
    if (widget._led) {
      _settle();
    } else if (old._led || widget.play != old.play || widget.repeat != old.repeat) {
      _started = true;
      _start();
    }
  }

  /// Listens to the scroll the child is in, when it follows one.
  void _attach() {
    // The scroll it moves in: not a list's own that stands still inside a
    // page that scrolls.
    ScrollableState? scroll = widget.follow == null ? null : Scrollable.maybeOf(context);
    while (scroll != null && scroll.widget.physics is NeverScrollableScrollPhysics) {
      scroll = Scrollable.maybeOf(scroll.context);
    }
    if (!identical(scroll, _scroll)) {
      _scroll?.position.removeListener(_followed);
      _scroll = scroll;
      scroll?.position.addListener(_followed);
    }
    final ValueNotifier<double>? screen = widget.follow == null ? null : ScreenScroll.maybeOf(context);
    if (!identical(screen, _screen)) {
      _screen?.removeListener(_followed);
      _screen = screen;
      screen?.addListener(_followed);
    }
    if (widget.follow?.entering ?? false) {
      _entering.add(this);
      _lookAfterFrames();
    } else {
      _entering.remove(this);
    }
    if (widget.follow != null) {
      // Where it is on the page is known once the page is laid out.
      WidgetsBinding.instance.addPostFrameCallback((_) => _followed());
    }
  }

  /// Works out how far along its poses the scroll puts the child.
  void _followed() {
    final Follow? follow = widget.follow;
    if (!mounted || follow == null) {
      return;
    }
    if (SchedulerBinding.instance.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      // The scroll moved while the frame was being laid out: nothing may
      // be built again now.
      WidgetsBinding.instance.addPostFrameCallback((_) => _followed());
      return;
    }
    final ScrollableState? scroll = _scroll;
    if (!follow.entering) {
      // The scroll it is in, while that one can move; otherwise how far
      // the screen around it has scrolled.
      final bool moves =
          scroll != null &&
          scroll.position.hasContentDimensions &&
          scroll.position.maxScrollExtent > scroll.position.minScrollExtent;
      final double pixels = moves ? scroll.position.pixels : (_screen?.value ?? 0);
      _share.value = ((pixels - follow.from) / follow.over).clamp(0, 1);
      return;
    }
    if (scroll == null || !scroll.position.hasPixels) {
      _share.value = 1;
      return;
    }
    final ScrollPosition position = scroll.position;
    if (_reduced) {
      _share.value = 1;
      return;
    }
    final RenderObject? here = context.findRenderObject();
    final RenderObject? room = scroll.context.findRenderObject();
    if (here is! RenderBox || !here.attached || !here.hasSize || room == null || !position.hasViewportDimension) {
      return;
    }
    // The scroll's own window onto what it holds: the outermost between
    // the child and the scroll.
    RenderAbstractViewport? window;
    for (RenderObject? at = here.parent; at != null && !identical(at, room); at = at.parent) {
      if (at is RenderAbstractViewport) {
        window = at;
      }
    }
    if (window == null) {
      _share.value = 1;
      return;
    }
    // How far the scroll must go for the child's leading edge to be at the
    // window's: less where it is now is how far in the child's edge is.
    final double lead = window.getOffsetToReveal(here, 0).offset - position.pixels;
    // All of it is in once it has come in by its own length, or by the
    // window's when it is the longer.
    final double own = position.axis == Axis.vertical ? here.size.height : here.size.width;
    final double whole = own < position.viewportDimension ? own : position.viewportDimension;
    _share.value = whole <= 0 ? 1 : ((position.viewportDimension - lead) / whole).clamp(0, 1);
  }

  void _settle() {
    _waiting?.cancel();
    _run
      ..stop()
      ..value = widget.repeat ? 0 : 1;
  }

  void _start() {
    if (_reduced || widget.poses.length < 2) {
      _settle();
      return;
    }
    _waiting?.cancel();
    _run
      ..stop()
      ..value = 0;
    void go() {
      if (!mounted) {
        return;
      }
      if (widget.repeat) {
        _run.repeat();
      } else {
        _run.forward(from: 0);
      }
    }

    if (widget.delay > Duration.zero) {
      _waiting = Timer(widget.delay, go);
    } else {
      go();
    }
  }

  @override
  void dispose() {
    _waiting?.cancel();
    _entering.remove(this);
    _screen?.removeListener(_followed);
    _scroll?.position.removeListener(_followed);
    _share.dispose();
    _run.dispose();
    super.dispose();
  }

  Pose _at(double t) {
    final List<Pose> poses = widget.poses;
    if (poses.length == 1) {
      return poses.single;
    }
    final Ease ease = widget.ease ?? (widget._led ? Ease.steady : Ease.enter);
    // Each stretch between two poses takes the same time and eases alone.
    final double along = t.clamp(0, 1) * (poses.length - 1);
    final int stretch = math.min(along.floor(), poses.length - 2);
    return Pose.between(poses[stretch], poses[stretch + 1], ease.curve.transform(along - stretch));
  }

  @override
  Widget build(BuildContext context) {
    final double? at = widget.at;
    return AnimatedBuilder(
      animation: at != null
          ? const AlwaysStoppedAnimation<double>(0)
          : widget.follow != null
          ? _share
          : _run,
      child: widget.child,
      builder: (BuildContext context, Widget? child) {
        final Pose pose = _at(at ?? (widget.follow != null ? _share.value : _run.value));
        return Opacity(
          opacity: pose.opacity.clamp(0, 1),
          // What is clear only until the reader scrolls to it, or drags
          // it back, is still there for a screen reader.
          alwaysIncludeSemantics: widget._led,
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..translateByDouble(pose.moveX, pose.moveY, 0, 1)
              ..rotateZ(pose.rotate * math.pi / 180)
              ..scaleByDouble(pose.scale, pose.scale, 1, 1),
            child: pose.shiftX == 0 && pose.shiftY == 0
                ? child
                : FractionalTranslation(
                    translation: Offset(
                      Directionality.maybeOf(context) == TextDirection.rtl ? -pose.shiftX : pose.shiftX,
                      pose.shiftY,
                    ),
                    child: child,
                  ),
          ),
        );
      },
    );
  }
}
