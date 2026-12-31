import 'package:featherline/featherline.dart';

/// A checkbox. [label] is what screen readers announce; it is required so a
/// checkbox can never ship unlabelled.
///
/// It shows only the box: put it in a `Tile` to give it words on screen.
class Check extends Component {
  /// A checkbox that is ticked when [value] is true.
  const Check(this.value, {super.key, required this.label, required this.onChanged, this.style});

  /// Whether it is ticked.
  final bool value;

  /// What screen readers announce.
  final String label;

  /// Called with the new value when it is tapped. Null switches it off.
  final ValueChanged<bool>? onChanged;

  /// A look for this one checkbox: `selected:` is the look when ticked, and
  /// `ink` the colour of the tick.
  final Style? style;

  static const Style _look = Style(
    fill: Tint.background,
    border: Tint.muted,
    borderWidth: 2,
    radius: 6,
    ink: Tint.onPrimary,
    selected: Style(fill: Tint.primary, border: Tint.primary),
    focused: Style(border: Tint.text),
  );

  @override
  Widget build() {
    final ValueChanged<bool>? onChanged = this.onChanged;
    return Pressable(
      label: label,
      checked: value,
      onTap: onChanged == null ? null : () => onChanged(!value),
      // In the middle of its touch target.
      builder: (context, press) => Styled(
        center: true,
        child: Styled(
          base: _look,
          slots: const [StyleSlot.check],
          style: style,
          press: press,
          child: value ? Draw(width: 24, height: 24, label: null, _tick) : const SizedBox(width: 24, height: 24),
        ),
      ),
    );
  }

  static void _tick(Canvas canvas, Size size, Paints paints) {
    final Path tick = Path()
      ..moveTo(size.width * 0.22, size.height * 0.52)
      ..lineTo(size.width * 0.43, size.height * 0.72)
      ..lineTo(size.width * 0.78, size.height * 0.30);
    canvas.drawPath(tick, paints.stroke(Tint.ink, width: 2.5));
  }
}
