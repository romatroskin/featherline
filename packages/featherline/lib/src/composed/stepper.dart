import 'package:featherline/featherline.dart';

/// A whole number raised and lowered one step at a time. Bound to a piece
/// of state, like `Input`.
///
/// ```dart
/// final guests = state(2);
///
/// Stepper(guests, label: 'Guests', min: 1, max: 12)
/// ```
///
/// The button that would leave the range is disabled.
class Stepper extends Component {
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

  // A square to press, in the shape that holds both: darker while pressed,
  // outlined with the keyboard on it, faint when it would leave the range.
  static const Style _button = Style(
    width: 48,
    height: 48,
    fill: Tint.surface,
    border: Tint.surface,
    borderWidth: 2,
    pressed: Style(fill: Tint.border),
    focused: Style(border: Tint.text),
    disabled: Style(ink: Tint.muted),
  );

  Widget _stepButton(String sign, VoidCallback? onTap) => Pressable(
    onTap: onTap,
    builder: (context, press) => Styled(
      style: _button,
      press: press,
      center: true,
      child: Text(sign, kind: TextKind.heading),
    ),
  );

  @override
  Widget build() {
    final int current = value().clamp(min, max);
    final bool canLower = enabled && current > min;
    final bool canRaise = enabled && current < max;
    // From the value as it is when pressed, so two presses in one frame both count.
    void lower() => value.set((value.peek() - step).clamp(min, max));
    void raise() => value.set((value.peek() + step).clamp(min, max));
    return Meaning(
      label: label,
      value: formatNumber(current),
      onRaise: canRaise ? raise : null,
      onLower: canLower ? lower : null,
      raised: formatNumber((current + step).clamp(min, max)),
      lowered: formatNumber((current - step).clamp(min, max)),
      child: Row([
        Expanded(child: Text(label)),
        // One soft shape holding both buttons and the number, like a field.
        Styled(
          style: const Style(fill: Tint.surface),
          child: Row(gap: Gap.none, [
            _stepButton('\u2212', canLower ? lower : null),
            Styled(
              style: Style(minWidth: 40, ink: enabled ? null : Tint.muted),
              center: true,
              child: Text(formatNumber(current)),
            ),
            _stepButton('+', canRaise ? raise : null),
          ]),
        ),
      ]),
    );
  }
}
