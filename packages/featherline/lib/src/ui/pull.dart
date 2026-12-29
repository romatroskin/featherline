import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter/widgets.dart' hide Column, Icon, Image, Page, Row, Text;
import 'package:flutter/widgets.dart' as fl;

import '../core/reactive.dart';
import 'components.dart';
import 'labels.dart';
import 'tokens.dart';

/// A number that follows a finger, for components that are dragged.
///
/// The user drags along [axis] and the number, in logical pixels, moves
/// with the finger between the smallest and largest of [stops]. When the
/// finger lifts, it settles on the stop it is nearest, or the next one in
/// the direction of a flick:
///
/// ```dart
/// Pull(
///   axis: Axis.horizontal,
///   stops: const [-160, 0],
///   builder: (double pulled) => fl.Transform.translate(offset: fl.Offset(pulled, 0), child: card),
/// )
/// ```
///
/// Pass a state as [at] to know which stop it rests on, and to move it
/// from outside: setting the state sends the number there.
///
/// ```dart
/// final Cell<double> drawer = state(0.0);
/// drawer.set(0);        // close it
/// ```
///
/// Settling takes the theme's `Tokens.motion`, and no time when the device
/// asks for reduced motion.
///
/// A drag cannot be done from a keyboard or by a screen reader, so a
/// component built on this gives another way to do the same thing, as
/// [Swipe] does with actions a screen reader can call.
///
/// This is what [Swipe] is made of.
class Pull extends StatefulWidget {
  /// A number dragged along [axis] between [stops].
  const Pull({super.key, required this.axis, required this.stops, required this.builder, this.at, this.enabled = true});

  /// The direction of the drag.
  final Axis axis;

  /// Where the number can rest, in logical pixels. It cannot be dragged
  /// past the smallest or the largest.
  final List<double> stops;

  /// Builds with the number as it is now.
  final Widget Function(double pulled) builder;

  /// The stop the number rests on. Written when it settles; setting it
  /// sends the number there.
  final Cell<double>? at;

  /// Whether it can be dragged.
  final bool enabled;

  @override
  State<Pull> createState() => _PullState();
}

class _PullState extends State<Pull> with SingleTickerProviderStateMixin {
  late final AnimationController _pulled = AnimationController.unbounded(vsync: this, value: _nearest(_start));
  Effect? _following;

  double get _start => widget.at?.peek() ?? 0;

  double get _least => widget.stops.reduce((double a, double b) => a < b ? a : b);

  double get _most => widget.stops.reduce((double a, double b) => a > b ? a : b);

  double _nearest(double to) => widget.stops.reduce((double a, double b) => (a - to).abs() <= (b - to).abs() ? a : b);

  @override
  void initState() {
    super.initState();
    _follow();
  }

  @override
  void didUpdateWidget(Pull old) {
    super.didUpdateWidget(old);
    if (!identical(widget.at, old.at)) {
      _follow();
    }
    // The stops may have moved, as when an action is added to a row.
    final double value = _pulled.value;
    if (!_dragging && !_pulled.isAnimating && !widget.stops.contains(value)) {
      _pulled.value = _nearest(value);
    }
  }

  /// Goes where [Pull.at] says whenever it is set from outside.
  void _follow() {
    _following?.dispose();
    final Cell<double>? at = widget.at;
    _following = at == null
        ? null
        : effect(() {
            final double wanted = at();
            if (mounted && wanted != _resting) {
              _settle(_nearest(wanted));
            }
          });
  }

  /// The stop last settled on or headed for.
  late double _resting = _nearest(_start);

  /// Whether a finger is on it now.
  bool _dragging = false;

  void _settle(double stop) {
    _dragging = false;
    _resting = stop;
    final Cell<double>? at = widget.at;
    if (at != null && at.peek() != stop) {
      at.set(stop);
    }
    final bool reduced = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final Duration time = reduced ? Duration.zero : TokenTheme.of(context).motion;
    if (time == Duration.zero) {
      _pulled.value = stop;
    } else {
      _pulled.animateTo(stop, duration: time, curve: Curves.easeOut);
    }
  }

  void _moved(DragUpdateDetails details) {
    _dragging = true;
    _pulled
      ..stop()
      ..value = (_pulled.value + (details.primaryDelta ?? 0)).clamp(_least, _most);
  }

  void _released(DragEndDetails details) {
    final double speed = details.primaryVelocity ?? 0;
    final double value = _pulled.value;
    // A flick carries on to the next stop that way; otherwise the nearest.
    double stop = _nearest(value);
    if (speed.abs() > 300) {
      final Iterable<double> ahead = widget.stops.where((double s) => speed > 0 ? s > value : s < value);
      if (ahead.isNotEmpty) {
        stop = ahead.reduce((double a, double b) => (a - value).abs() <= (b - value).abs() ? a : b);
      }
    }
    _settle(stop);
  }

  @override
  void dispose() {
    _following?.dispose();
    _pulled.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool sideways = widget.axis == Axis.horizontal;
    final bool on = widget.enabled && widget.stops.length > 1;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragUpdate: on && sideways ? _moved : null,
      onHorizontalDragEnd: on && sideways ? _released : null,
      onHorizontalDragCancel: on && sideways ? () => _settle(_nearest(_pulled.value)) : null,
      onVerticalDragUpdate: on && !sideways ? _moved : null,
      onVerticalDragEnd: on && !sideways ? _released : null,
      onVerticalDragCancel: on && !sideways ? () => _settle(_nearest(_pulled.value)) : null,
      child: AnimatedBuilder(animation: _pulled, builder: (_, _) => widget.builder(_pulled.value)),
    );
  }
}

/// One thing a [Swipe] offers behind its row.
class SwipeAction {
  /// An action saying [label] that calls [onTap] when chosen.
  const SwipeAction(this.label, {required this.onTap, this.tone = Tone.primary});

  /// What the action says.
  final String label;

  /// Called when the action is chosen, after the row has closed.
  final VoidCallback onTap;

  /// What it is about, which decides its colours. Use [Tone.danger] for
  /// one that destroys something.
  final Tone tone;
}

/// A row that can be pulled aside to show things to do with it.
///
/// ```dart
/// Swipe(
///   end: [
///     SwipeAction('Archive', onTap: () => archive(order)),
///     SwipeAction('Delete', tone: .danger, onTap: () => delete(order)),
///   ],
///   child: Tile(order.title, subtitle: order.detail),
/// )
/// ```
///
/// [end] is behind the side where a line of text ends, shown by pulling
/// the row toward where it starts; [start] is behind the other side. The
/// row stays open when pulled far enough or flicked, and closes when an
/// action is chosen, when the row is tapped, or when another row opens.
///
/// A screen reader offers the same actions on the row itself, by name,
/// with no pulling. The keyboard cannot pull, so on a screen used with one
/// give the actions another way too, such as a `Menu` in the row.
class Swipe extends StatefulWidget {
  /// [child], with [start] and [end] actions behind it.
  const Swipe({
    super.key,
    required this.child,
    this.start = const <SwipeAction>[],
    this.end = const <SwipeAction>[],
    this.actionWidth = 88,
  });

  /// The row.
  final Widget child;

  /// Actions behind the side where text starts.
  final List<SwipeAction> start;

  /// Actions behind the side where text ends.
  final List<SwipeAction> end;

  /// How wide each action is.
  final double actionWidth;

  @override
  State<Swipe> createState() => _SwipeState();
}

class _SwipeState extends State<Swipe> {
  /// The row that is open, so that opening another closes it.
  static _SwipeState? _openRow;

  final Cell<double> _at = state(0.0);
  Effect? _watching;

  @override
  void initState() {
    super.initState();
    _watching = effect(() {
      final bool open = _at() != 0;
      if (open && !identical(_openRow, this)) {
        final _SwipeState? other = _openRow;
        _openRow = this;
        other?._close();
      } else if (!open && identical(_openRow, this)) {
        _openRow = null;
      }
    });
  }

  @override
  void dispose() {
    _watching?.dispose();
    if (identical(_openRow, this)) {
      _openRow = null;
    }
    super.dispose();
  }

  void _close() {
    if (mounted) {
      _at.set(0);
    }
  }

  void _choose(SwipeAction action) {
    _close();
    action.onTap();
  }

  Widget _action(BuildContext context, SwipeAction action, {required bool reachable}) {
    final Tokens tokens = TokenTheme.of(context);
    // Each pair is one the theme is checked for, so the words can be read.
    final (Color fill, Color ink) = switch (action.tone) {
      Tone.neutral => (tokens.surface, tokens.text),
      Tone.primary => (tokens.primary, tokens.onPrimary),
      Tone.danger => (tokens.danger, tokens.background),
      Tone.success => (tokens.success, tokens.background),
      Tone.warning => (tokens.warning, tokens.background),
    };
    return SizedBox(
      width: widget.actionWidth,
      // On the way open or closed the action shows but cannot be pressed.
      child: IgnorePointer(
        ignoring: !reachable,
        child: Pressable(
          label: action.label,
          onTap: () => _choose(action),
          builder: (_, _) => ColoredBox(
            color: fill,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: fl.Text(
                  action.label,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: tokens.textStyle(.caption).copyWith(color: ink, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Tokens tokens = TokenTheme.of(context);
    final bool leftToRight = Directionality.of(context) == TextDirection.ltr;
    final double startWidth = widget.start.length * widget.actionWidth;
    final double endWidth = widget.end.length * widget.actionWidth;
    // Pulled toward where text starts, the row shows what is behind its
    // end. On the screen that is a move to the left in English.
    final double towardStart = leftToRight ? -1 : 1;
    final List<double> stops = <double>[
      if (endWidth > 0) towardStart * endWidth,
      0,
      if (startWidth > 0) -towardStart * startWidth,
    ];

    return Pull(
      axis: Axis.horizontal,
      stops: stops,
      at: _at,
      builder: (double pulled) {
        final bool open = pulled != 0;
        // Which side shows depends on which way the row has moved.
        final bool showsEnd = pulled * towardStart > 0;
        final List<SwipeAction> behind = !open ? const <SwipeAction>[] : (showsEnd ? widget.end : widget.start);
        final bool resting = stops.contains(pulled);
        // What slides aside is cut at the row's own edges, so it does not
        // show over what is beside the row.
        return ClipRect(
          child: Stack(
            children: <Widget>[
              if (behind.isNotEmpty)
                Positioned.fill(
                  child: fl.Row(
                    mainAxisAlignment: showsEnd ? MainAxisAlignment.end : MainAxisAlignment.start,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      for (final SwipeAction action in behind) _action(context, action, reachable: resting),
                    ],
                  ),
                ),
              Transform.translate(
                offset: Offset(pulled, 0),
                child: Semantics(
                  // A screen reader does these by name, without pulling.
                  customSemanticsActions: <CustomSemanticsAction, VoidCallback>{
                    for (final SwipeAction action in <SwipeAction>[...widget.start, ...widget.end])
                      CustomSemanticsAction(label: action.label): () => _choose(action),
                  },
                  child: GestureDetector(
                    // While open, a tap on the row closes it and does nothing
                    // else.
                    behavior: open ? HitTestBehavior.opaque : HitTestBehavior.deferToChild,
                    onTap: open ? _close : null,
                    child: IgnorePointer(
                      ignoring: open,
                      child: ColoredBox(color: tokens.background, child: widget.child),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
