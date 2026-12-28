import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' hide Column, Icon, Image, Page, Row, Text;
import 'package:flutter/widgets.dart' as fl;

import '../core/format.dart';
import '../core/reactive.dart';
import 'components.dart';
import 'style.dart';
import 'tokens.dart';
import 'watch.dart';

Duration _motion(BuildContext context) =>
    (MediaQuery.maybeDisableAnimationsOf(context) ?? false) ? Duration.zero : TokenTheme.of(context).motion;

/// A number chosen by dragging along a track. Bound to a piece of state,
/// like [Input].
///
/// ```dart
/// final volume = state(0.5);
///
/// Slider(volume, label: 'Volume')
/// Slider(size, label: 'Text size', min: 12, max: 32, step: 2, format: (v) => '${v.round()} pt')
/// ```
///
/// The value is shown beside the label, as a percentage of the range unless
/// [format] says otherwise. A tap on the track moves the knob there, the
/// arrow keys move it one step, and screen readers can raise and lower it.
class Slider extends StatelessWidget {
  /// A slider between [min] and [max], bound to [value].
  const Slider(
    this.value, {
    super.key,
    required this.label,
    this.min = 0,
    this.max = 1,
    this.step,
    this.format,
    this.enabled = true,
  }) : assert(max > min, 'A slider needs max to be greater than min.'),
       assert(step == null || step > 0, 'A step is greater than zero.');

  /// The state holding the number.
  final Cell<double> value;

  /// Shown above the track, and what a screen reader says.
  final String label;

  /// The value at the start of the track.
  final double min;

  /// The value at the end of the track.
  final double max;

  /// The distance between values that can be chosen. Without it the knob
  /// moves freely, and the arrow keys move it a twentieth of the range.
  final double? step;

  /// Writes the value for the user, as in `(v) => '${v.round()} pt'`.
  /// Without it the value is shown as a percentage of the range.
  final String Function(double value)? format;

  /// Whether the user can move the knob.
  final bool enabled;

  double _fit(double raw) {
    final double held = raw.clamp(min, max);
    final double? by = step;
    if (by == null) {
      return held;
    }
    return (min + ((held - min) / by).round() * by).clamp(min, max);
  }

  double get _nudge => step ?? (max - min) / 20;

  String _say(double current) => format?.call(current) ?? formatPercent((current - min) / (max - min));

  @override
  Widget build(BuildContext context) {
    final Tokens tokens = TokenTheme.of(context);
    final bool leftToRight = Directionality.of(context) == TextDirection.ltr;
    // The track follows the state on its own; a component's build is not tracked.
    return Watch(() {
      final double current = value().clamp(min, max);
      final double part = (current - min) / (max - min);
      void move(double to) {
        final double next = _fit(to);
        if (next != value()) {
          value.set(next);
        }
      }

      return Semantics(
        container: true,
        slider: true,
        enabled: enabled,
        label: label,
        value: _say(current),
        increasedValue: enabled && current < max ? _say(_fit(current + _nudge)) : null,
        decreasedValue: enabled && current > min ? _say(_fit(current - _nudge)) : null,
        // Steps start from the value as it is when they happen, not as it was
        // when this was last drawn, so two in one frame both count.
        onIncrease: enabled && current < max ? () => move(value.peek() + _nudge) : null,
        onDecrease: enabled && current > min ? () => move(value.peek() - _nudge) : null,
        child: ExcludeSemantics(
          child: fl.Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              fl.Row(
                children: <Widget>[
                  Expanded(child: Text(label, kind: .caption)),
                  Text(_say(current), kind: .caption),
                ],
              ),
              _Track(
                part: part,
                enabled: enabled,
                tokens: tokens,
                onPlace: (double fraction) => move(min + (leftToRight ? fraction : 1 - fraction) * (max - min)),
                onStep: (int steps) => move(value.peek() + steps * _nudge * (leftToRight ? 1 : -1)),
                mirrored: !leftToRight,
              ),
            ],
          ),
        ),
      );
    });
  }
}

class _Track extends StatefulWidget {
  const _Track({
    required this.part,
    required this.enabled,
    required this.tokens,
    required this.onPlace,
    required this.onStep,
    required this.mirrored,
  });

  final double part;
  final bool enabled;
  final Tokens tokens;

  /// Called with where along the track, from 0 at its left to 1 at its right.
  final void Function(double fraction) onPlace;

  /// Called with -1 for the left arrow key and 1 for the right.
  final void Function(int steps) onStep;
  final bool mirrored;

  @override
  State<_Track> createState() => _TrackState();
}

class _TrackState extends State<_Track> {
  static const double _knob = 26;
  static const double _track = 6;
  bool _focused = false;
  bool _held = false;

  void _place(Offset local, double width) {
    final double usable = width - _knob;
    widget.onPlace(usable <= 0 ? 0 : ((local.dx - _knob / 2) / usable).clamp(0, 1));
  }

  KeyEventResult _key(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) {
      return KeyEventResult.ignored;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
      widget.onStep(1);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
      widget.onStep(-1);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final Tokens tokens = widget.tokens;
    final Color ink = widget.enabled ? tokens.primary : tokens.muted;
    return Focus(
      canRequestFocus: widget.enabled,
      onFocusChange: (bool focused) => setState(() => _focused = focused),
      onKeyEvent: widget.enabled ? _key : null,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final double width = constraints.maxWidth;
          final double shown = widget.mirrored ? 1 - widget.part : widget.part;
          final double left = (width - _knob) * shown;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: widget.enabled ? (TapDownDetails details) => _place(details.localPosition, width) : null,
            onHorizontalDragStart: widget.enabled
                ? (DragStartDetails details) {
                    setState(() => _held = true);
                    _place(details.localPosition, width);
                  }
                : null,
            onHorizontalDragUpdate: widget.enabled
                ? (DragUpdateDetails details) => _place(details.localPosition, width)
                : null,
            onHorizontalDragEnd: widget.enabled ? (_) => setState(() => _held = false) : null,
            onHorizontalDragCancel: widget.enabled ? () => setState(() => _held = false) : null,
            child: SizedBox(
              height: 48,
              child: Stack(
                alignment: Alignment.centerLeft,
                children: <Widget>[
                  Container(
                    height: _track,
                    margin: const EdgeInsets.symmetric(horizontal: _knob / 2),
                    decoration: BoxDecoration(color: tokens.border, borderRadius: BorderRadius.circular(_track / 2)),
                  ),
                  // The filled part runs from the start of the track to the knob.
                  Positioned(
                    left: widget.mirrored ? left + _knob / 2 : _knob / 2,
                    width: widget.mirrored ? width - _knob - left : left,
                    child: Container(
                      height: _track,
                      decoration: BoxDecoration(color: ink, borderRadius: BorderRadius.circular(_track / 2)),
                    ),
                  ),
                  AnimatedPositioned(
                    duration: _held ? Duration.zero : _motion(context),
                    left: left,
                    child: Container(
                      width: _knob,
                      height: _knob,
                      // A filled knob, like the filled buttons and segments around
                      // it, with a ring in the page's colour so it stands off the
                      // track. The ring darkens with the keyboard on it.
                      decoration: BoxDecoration(
                        color: ink,
                        shape: BoxShape.circle,
                        border: Border.all(color: _focused ? tokens.text : tokens.background, width: _held ? 2 : 3),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// A whole number raised and lowered one step at a time. Bound to a piece
/// of state, like [Input].
///
/// ```dart
/// final guests = state(2);
///
/// Stepper(guests, label: 'Guests', min: 1, max: 12)
/// ```
///
/// The button that would leave the range is disabled.
class Stepper extends StatelessWidget {
  /// A stepper between [min] and [max], bound to [value].
  const Stepper(
    this.value, {
    super.key,
    required this.label,
    this.min = 0,
    this.max = 99,
    this.step = 1,
    this.enabled = true,
  }) : assert(max > min, 'A stepper needs max to be greater than min.'),
       assert(step > 0, 'A step is greater than zero.');

  /// The state holding the number.
  final Cell<int> value;

  /// Shown beside the number, and what a screen reader says.
  final String label;

  /// The lowest value that can be reached.
  final int min;

  /// The highest value that can be reached.
  final int max;

  /// How much one press changes the value.
  final int step;

  /// Whether the user can change the number.
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final Tokens tokens = TokenTheme.of(context);
    // The number follows the state on its own; a component's build is not tracked.
    return Watch(() {
      final int current = value().clamp(min, max);
      final bool canLower = enabled && current > min;
      final bool canRaise = enabled && current < max;
      // From the value as it is when pressed, so two presses in one frame both count.
      void lower() => value.set((value.peek() - step).clamp(min, max));
      void raise() => value.set((value.peek() + step).clamp(min, max));
      return Semantics(
        container: true,
        enabled: enabled,
        label: label,
        value: formatNumber(current),
        increasedValue: canRaise ? formatNumber((current + step).clamp(min, max)) : null,
        decreasedValue: canLower ? formatNumber((current - step).clamp(min, max)) : null,
        onIncrease: canRaise ? raise : null,
        onDecrease: canLower ? lower : null,
        child: ExcludeSemantics(
          child: fl.Row(
            children: <Widget>[
              Expanded(child: Text(label)),
              // One soft shape holding both buttons and the number, like a field.
              DecoratedBox(
                decoration: BoxDecoration(color: tokens.surface, borderRadius: BorderRadius.circular(tokens.radius)),
                child: fl.Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    _StepButton(sign: '\u2212', onTap: canLower ? lower : null, tokens: tokens),
                    ConstrainedBox(
                      constraints: const BoxConstraints(minWidth: 40),
                      child: Center(child: Text(formatNumber(current), color: enabled ? null : tokens.muted)),
                    ),
                    _StepButton(sign: '+', onTap: canRaise ? raise : null, tokens: tokens),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.sign, required this.onTap, required this.tokens});

  final String sign;
  final VoidCallback? onTap;
  final Tokens tokens;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      builder: (BuildContext context, Press press) => SizedBox(
        width: 48,
        height: 48,
        child: AnimatedContainer(
          duration: _motion(context),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: press.pressed ? tokens.border : tokens.surface,
            borderRadius: BorderRadius.circular(tokens.radius),
            border: Border.all(color: press.focused ? tokens.text : tokens.surface, width: 2),
          ),
          child: Text(sign, kind: TextKind.heading, color: !press.enabled ? tokens.muted : tokens.text),
        ),
      ),
    );
  }
}
