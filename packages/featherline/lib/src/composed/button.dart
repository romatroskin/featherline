import 'package:featherline/featherline.dart';

/// A button with a text label. Pass null as [onTap] to disable it.
///
/// Its look comes from three layers: the button's own, the app's
/// (`Tokens.styles`), and [style] for this one button.
class Button extends Component {
  /// A button that says [label].
  const Button(this.label, {super.key, required this.onTap, this.kind = ButtonKind.primary, this.style});

  /// The words on it.
  final String label;

  /// What a tap does. Null switches the button off.
  final VoidCallback? onTap;

  /// How much the button stands out.
  final ButtonKind kind;

  /// A look for this one button, over its own and the app's.
  final Style? style;

  @override
  Widget build() => Pressable(
    label: label,
    onTap: onTap,
    builder: (context, press) => Styled(
      base: switch (kind) {
        ButtonKind.primary => const Style(fill: Tint.primary, ink: Tint.onPrimary),
        ButtonKind.secondary => const Style(fill: Tint.surface, ink: Tint.text),
        ButtonKind.danger => const Style(fill: Tint.danger, ink: Tint.background),
      }.merge(const Style(padX: Gap.md, padY: Gap.sm, weight: FontWeight.w600)),
      slots: [
        StyleSlot.button,
        switch (kind) {
          ButtonKind.primary => StyleSlot.primaryButton,
          ButtonKind.secondary => StyleSlot.secondaryButton,
          ButtonKind.danger => StyleSlot.dangerButton,
        },
      ],
      style: style,
      press: press,
      center: true,
      child: Text(label, maxLines: 1),
    ),
  );
}
