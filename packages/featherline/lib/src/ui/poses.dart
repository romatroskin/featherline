import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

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
    this.ease = Ease.enter,
    this.repeat = false,
    this.play,
  });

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

  /// How it gathers and loses speed between one pose and the next.
  final Ease ease;

  /// Whether it runs without end.
  final bool repeat;

  /// When this changes, it runs again from the start.
  final Object? play;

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

  bool get _reduced => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _run.duration = widget.duration ?? TokenTheme.of(context).motion * 2;
    if (!_started) {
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
    if (widget.play != old.play || widget.repeat != old.repeat) {
      _start();
    }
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
    _run.dispose();
    super.dispose();
  }

  Pose _at(double t) {
    final List<Pose> poses = widget.poses;
    if (poses.length == 1) {
      return poses.single;
    }
    // Each stretch between two poses takes the same time and eases alone.
    final double along = t.clamp(0, 1) * (poses.length - 1);
    final int stretch = math.min(along.floor(), poses.length - 2);
    return Pose.between(poses[stretch], poses[stretch + 1], widget.ease.curve.transform(along - stretch));
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _run,
      child: widget.child,
      builder: (BuildContext context, Widget? child) {
        final Pose pose = _at(_run.value);
        return Opacity(
          opacity: pose.opacity.clamp(0, 1),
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
