import 'package:featherline/featherline.dart';

/// An on/off switch. Use it for a setting that takes effect at once; use
/// `Check` for something the user confirms later, such as a form.
///
/// It shows only the switch: put it in a `Tile` to give it words on screen.
class Switch extends Component {
  /// A switch that is on when [value] is true.
  const Switch(this.value, {super.key, required this.label, required this.onChanged, this.style});

  /// Whether it is on.
  final bool value;

  /// What screen readers announce.
  final String label;

  /// Called with the new value when it is tapped. Null switches it off.
  final ValueChanged<bool>? onChanged;

  /// A look for this one switch: `selected:` is the look when on, and `ink`
  /// the colour of the knob.
  final Style? style;

  static const Style _look = Style(
    fill: Tint.surface,
    border: Tint.muted,
    borderWidth: 2,
    radius: 16,
    ink: Tint.muted,
    width: 52,
    height: 32,
    selected: Style(fill: Tint.primary, border: Tint.primary, ink: Tint.onPrimary),
    focused: Style(border: Tint.text),
  );

  @override
  Widget build() {
    final ValueChanged<bool>? onChanged = this.onChanged;
    return Pressable(
      label: label,
      toggled: value,
      onTap: onChanged == null ? null : () => onChanged(!value),
      // In the middle of its touch target.
      builder: (context, press) => Styled(
        center: true,
        child: Styled(
          base: _look,
          slots: const [StyleSlot.toggle],
          style: style,
          press: press,
          center: true,
          // The knob, in the track's ink: ten pixels either side of the
          // middle, toward the end of a line when on.
          child: Styled(
            style: Style(fill: Tint.ink, radius: 999, width: 22, height: 22, shiftX: value ? 10 / 22 : -10 / 22),
          ),
        ),
      ),
    );
  }
}
