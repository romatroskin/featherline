import 'dart:math' as math;

import 'package:flutter/widgets.dart' hide Column, Icon, Image, Page, Row, Text;
import 'package:flutter/widgets.dart' as fl;

import '../core/reactive.dart';
import 'components.dart';
import 'marks.dart';
import 'style.dart';
import 'tokens.dart';
import 'watch.dart';

/// A number that moves, for components that animate.
///
/// Give it where the number should be and it eases there, calling [builder]
/// with the number on the way:
///
/// ```dart
/// Animated(
///   value: open ? 1 : 0,
///   builder: (double shown) => fl.Opacity(opacity: shown, child: panel),
/// )
/// ```
///
/// When [value] changes, the number sets off from wherever it is now, so a
/// change halfway through another does not jump. It takes the theme's
/// `Tokens.motion`, or [duration], and no time at all when the device asks
/// for reduced motion: then the number is simply the new value.
///
/// [Animated.loop] is a number that keeps going round, for something that
/// shows work in progress.
///
/// This is what [Unfold], [Accordion], [Progress] and [Skeleton] are made
/// of.
class Animated extends StatefulWidget {
  /// A number that eases to [value] whenever it changes.
  const Animated({super.key, required double this.value, required this.builder, this.duration, this.curve})
    : period = null;

  /// A number that runs from 0 up to 1 every [period], again and again.
  ///
  /// When the device asks for reduced motion it stays at 0, so write the
  /// builder so that 0 is a look that can stand still.
  const Animated.loop({super.key, required this.builder, Duration this.period = const Duration(milliseconds: 1200)})
    : value = null,
      duration = null,
      curve = null;

  /// Where the number should be.
  final double? value;

  /// How long one round of a loop takes.
  final Duration? period;

  /// Builds with the number as it is now.
  final Widget Function(double value) builder;

  /// How long a change takes. The theme's `Tokens.motion` when left out.
  final Duration? duration;

  /// How the number speeds up and slows down. Slowing to a stop when left
  /// out.
  final Curve? curve;

  @override
  State<Animated> createState() => _AnimatedState();
}

class _AnimatedState extends State<Animated> with SingleTickerProviderStateMixin {
  AnimationController? _round;

  bool get _reduced => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _run();
  }

  @override
  void didUpdateWidget(Animated old) {
    super.didUpdateWidget(old);
    if (widget.period != old.period) {
      _round?.dispose();
      _round = null;
      _run();
    }
  }

  /// Starts or stops the loop to suit the widget and the device.
  void _run() {
    final Duration? period = widget.period;
    if (period == null) {
      return;
    }
    final AnimationController round = _round ??= AnimationController(vsync: this, duration: period);
    if (_reduced) {
      round
        ..stop()
        ..value = 0;
    } else if (!round.isAnimating) {
      round.repeat();
    }
  }

  @override
  void dispose() {
    _round?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AnimationController? round = _round;
    if (round != null) {
      return AnimatedBuilder(animation: round, builder: (_, _) => widget.builder(round.value));
    }
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: widget.value),
      duration: _reduced ? Duration.zero : (widget.duration ?? TokenTheme.of(context).motion),
      curve: widget.curve ?? Curves.easeOut,
      builder: (_, double value, _) => widget.builder(value),
    );
  }
}

/// Content that opens and closes by growing from nothing to its own height.
///
/// ```dart
/// Unfold(open: showDetails(), [
///   Text('Roasted on Monday'),
///   Text('Rest it a week'),
/// ])
/// ```
///
/// While closed the content is not on screen at all: it takes no room, and
/// neither the keyboard nor a screen reader can reach it.
class Unfold extends StatelessWidget {
  /// [children], in a column, showing while [open] is true.
  const Unfold(this.children, {super.key, required this.open, this.gap = Gap.md});

  /// What opens and closes.
  final List<Widget> children;

  /// Whether the content shows.
  final bool open;

  /// The space between the children.
  final Gap gap;

  @override
  Widget build(BuildContext context) {
    return Animated(
      value: open ? 1 : 0,
      builder: (double shown) {
        if (shown == 0) {
          return const SizedBox.shrink();
        }
        final Widget content = Column(gap: gap, children);
        return ClipRect(
          child: Align(
            alignment: AlignmentDirectional.topStart,
            heightFactor: shown,
            widthFactor: 1,
            // Half open, the content can be seen but not yet used.
            child: shown == 1
                ? content
                : ExcludeFocus(
                    child: IgnorePointer(
                      child: Opacity(opacity: shown, child: content),
                    ),
                  ),
          ),
        );
      },
    );
  }
}

/// A heading that opens and closes the content under it.
///
/// ```dart
/// Accordion('Shipping', [Text('Sent on Thursdays, by post.')])
/// Accordion('Returns', subtitle: 'Within 30 days', [Text('...')])
/// ```
///
/// One after another in a column they make a list of sections. Each keeps
/// whether it is open by itself, starting as [startOpen] says. To decide
/// from outside, for instance so that only one is open at a time, pass a
/// state as [open]:
///
/// ```dart
/// final Cell<String?> section = state<String?>(null);
/// ```
///
/// Screen readers are told the heading is a button and whether it is
/// expanded.
class Accordion extends StatefulWidget {
  /// A section called [title] that opens to show [children].
  const Accordion(this.title, this.children, {super.key, this.subtitle, this.open, this.startOpen = false, this.style});

  /// What the heading says.
  final String title;

  /// A second, quieter line under the title.
  final String? subtitle;

  /// What the section shows when open.
  final List<Widget> children;

  /// Whether the section is open, held outside. When left out the section
  /// keeps this itself.
  final Cell<bool>? open;

  /// Whether a section that keeps its own state starts open.
  final bool startOpen;

  /// A look for the heading in place of the standard one.
  final Style? style;

  static const Style _heading = Style(
    fill: Tint.none,
    radius: 8,
    minHeight: 48,
    hovered: Style(fill: Tint.surface),
  );

  @override
  State<Accordion> createState() => _AccordionState();
}

class _AccordionState extends State<Accordion> {
  late final Cell<bool> _own = state(widget.startOpen);

  Cell<bool> get _open => widget.open ?? _own;

  @override
  Widget build(BuildContext context) {
    final Tokens tokens = TokenTheme.of(context);
    final String? subtitle = widget.subtitle;
    // Follows the state on its own; a component's build is not tracked.
    return Watch(() {
      final bool open = _open();
      void toggle() => _open.set(!open);
      return fl.Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Semantics(
            button: true,
            expanded: open,
            label: subtitle == null ? widget.title : '${widget.title}, $subtitle',
            onTap: toggle,
            excludeSemantics: true,
            child: Pressable(
              onTap: toggle,
              builder: (BuildContext context, Press press) => styled(
                context: context,
                press: press,
                style: Accordion._heading.merge(widget.style),
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: tokens.size(.sm)),
                  child: fl.Row(
                    children: <Widget>[
                      Expanded(
                        child: fl.Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Text(widget.title, kind: .heading),
                            if (subtitle != null) Text(subtitle, kind: .caption),
                          ],
                        ),
                      ),
                      SizedBox(width: tokens.size(.sm)),
                      // The arrow points down when closed and up when open.
                      Animated(
                        value: open ? 1 : 0,
                        builder: (double turned) =>
                            Transform.rotate(angle: turned * math.pi, child: const Mark(MarkKind.down)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Unfold(open: open, <Widget>[
            Padding(
              padding: EdgeInsets.only(bottom: tokens.size(.md)),
              child: Column(widget.children),
            ),
          ]),
        ],
      );
    });
  }
}

/// A bar that fills as work gets done.
///
/// ```dart
/// Progress(roasted / total, label: 'Roasting')     // 0 to 1
/// Progress(null, label: 'Uploading')               // how far is not known
/// ```
///
/// A change eases to its new place. With no value the bar shows a part
/// that travels along it, for work whose length is not known; when the
/// device asks for reduced motion that part stands still.
///
/// Screen readers hear [label] and the amount as a percentage.
class Progress extends StatelessWidget {
  /// A bar filled to [value], between 0 and 1, or travelling when null.
  const Progress(this.value, {super.key, required this.label, this.height = 6, this.color});

  /// How much is done, from 0 to 1. Null when that is not known.
  final double? value;

  /// What is in progress, for screen readers.
  final String label;

  /// The thickness of the bar.
  final double height;

  /// The colour of the filled part. The theme's primary when left out.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final Tokens tokens = TokenTheme.of(context);
    final double? amount = value?.clamp(0, 1).toDouble();
    final Color fill = color ?? tokens.primary;

    Widget bar(double from, double to) => SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(painter: _BarPainter(tokens.border, fill, from, to)),
    );

    return Semantics(
      label: label,
      value: amount == null ? null : '${(amount * 100).round()}%',
      child: amount == null
          // A third of the bar, travelling from before its start to past
          // its end.
          ? Animated.loop(builder: (double round) => bar(round * 1.33 - 0.33, round * 1.33))
          : Animated(value: amount, builder: (double shown) => bar(0, shown)),
    );
  }
}

class _BarPainter extends CustomPainter {
  const _BarPainter(this.track, this.fill, this.from, this.to);

  final Color track;
  final Color fill;
  final double from;
  final double to;

  @override
  void paint(Canvas canvas, Size size) {
    final Radius round = Radius.circular(size.height / 2);
    canvas.drawRRect(RRect.fromRectAndRadius(Offset.zero & size, round), Paint()..color = track);
    final double start = from.clamp(0, 1) * size.width;
    final double end = to.clamp(0, 1) * size.width;
    if (end > start) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTRB(start, 0, end, size.height), round),
        Paint()..color = fill,
      );
    }
  }

  @override
  bool shouldRepaint(_BarPainter old) => track != old.track || fill != old.fill || from != old.from || to != old.to;
}

/// A quiet shape that stands in for content that is still loading.
///
/// ```dart
/// Skeleton(height: 120)                 // a picture or a card
/// Skeleton(width: 48, height: 48, radius: 24)   // an avatar
/// Skeleton.text(lines: 3)               // a paragraph
/// ```
///
/// It fades gently in and out to show that something is on its way, and
/// stands still when the device asks for reduced motion. Screen readers
/// skip it; say that the content is loading once, around the skeletons.
class Skeleton extends StatelessWidget {
  /// A block [width] by [height]. Without a width it is as wide as it can
  /// be.
  const Skeleton({super.key, this.width, this.height = 16, this.radius}) : lines = 1;

  /// [lines] lines of text, the last one shorter, as a paragraph ends.
  const Skeleton.text({super.key, this.lines = 3}) : width = null, height = 14, radius = 4;

  /// The width of the block. As wide as it can be when left out.
  final double? width;

  /// The height of the block, or of each line.
  final double height;

  /// The corner radius. The theme's when left out.
  final double? radius;

  /// How many lines to stand in for.
  final int lines;

  @override
  Widget build(BuildContext context) {
    final Tokens tokens = TokenTheme.of(context);

    Widget block({double? width, double fraction = 1}) {
      final Widget shape = SizedBox(
        width: width,
        height: height,
        child: DecoratedBox(
          decoration: BoxDecoration(color: tokens.border, borderRadius: BorderRadius.circular(radius ?? tokens.radius)),
        ),
      );
      // A column stretches its children; a block with a width of its own
      // keeps it, and one without takes its share of what there is.
      return width != null
          ? Align(alignment: AlignmentDirectional.centerStart, heightFactor: 1, child: shape)
          : FractionallySizedBox(widthFactor: fraction, alignment: AlignmentDirectional.centerStart, child: shape);
    }

    final Widget shape = lines <= 1
        ? block(width: width)
        : fl.Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              for (var i = 0; i < lines; i++) ...<Widget>[
                if (i > 0) SizedBox(height: tokens.size(.sm)),
                block(fraction: i == lines - 1 ? 0.6 : 1),
              ],
            ],
          );

    return ExcludeSemantics(
      // From full strength down to half and back, once a round.
      child: Animated.loop(
        builder: (double round) => Opacity(opacity: 0.75 + 0.25 * math.cos(round * 2 * math.pi), child: shape),
      ),
    );
  }
}
