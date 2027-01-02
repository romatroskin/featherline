import 'dart:math' as math;

import 'package:flutter/widgets.dart' hide Column, Icon, Image, Page, Row, Text;
import 'package:flutter/widgets.dart' as fl;

import '../core/reactive.dart';
import 'components.dart';
import 'marks.dart';
import 'style.dart';
import 'poses.dart';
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
  const Animated({super.key, required double this.value, required this.builder, this.duration, this.ease, this.curve})
    : period = null;

  /// A number that runs from 0 up to 1 every [period], again and again.
  ///
  /// When the device asks for reduced motion it stays at 0, so write the
  /// builder so that 0 is a look that can stand still.
  const Animated.loop({super.key, required this.builder, Duration this.period = const Duration(milliseconds: 1200)})
    : value = null,
      duration = null,
      ease = null,
      curve = null;

  /// Where the number should be.
  final double? value;

  /// How long one round of a loop takes.
  final Duration? period;

  /// Builds with the number as it is now.
  final Widget Function(double value) builder;

  /// How long a change takes. The theme's `Tokens.motion` when left out.
  final Duration? duration;

  /// How the number gathers and loses speed, as for a `Motion`. Slowing
  /// to a stop ([Ease.enter]) when left out.
  final Ease? ease;

  /// The same, as one of Flutter's own curves, for an app that reaches
  /// for raw Flutter. It is used in place of [ease] when both are given.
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
      curve: widget.curve ?? widget.ease?.curve ?? Curves.easeOut,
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
