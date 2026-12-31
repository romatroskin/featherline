import 'package:featherline/featherline.dart';

/// A message set apart on the screen: something to know, or something
/// wrong, that stays until it is dealt with.
///
/// ```dart
/// Callout('Orders placed today are roasted on Monday.')
/// Callout('The card was declined.', title: 'Payment failed', tone: .danger,
///     action: 'Try another card', onAction: changeCard)
/// Callout('Your trial ends on Friday.', tone: .warning, onDismiss: () => seen.set(true))
/// Callout('Saved on this device and on the server.', tone: .success)
/// ```
///
/// For something that happened and needs no answer, use `toast`; for a
/// question, `confirm`. A callout that reports a problem or a warning is
/// announced by screen readers when it appears.
class Callout extends Component {
  /// A callout that says [text].
  const Callout(
    this.text, {
    super.key,
    this.title,
    this.tone = Tone.primary,
    this.action,
    this.onAction,
    this.onDismiss,
  });

  /// What it says.
  final String text;

  /// A short heading above the text.
  final String? title;

  /// What it is about, which gives its colours.
  final Tone tone;

  /// The words of a button under the text. Shown only with [onAction].
  final String? action;

  /// What the button does.
  final VoidCallback? onAction;

  /// What closing it does. With this, a cross shows in its corner; without, it
  /// cannot be closed.
  final VoidCallback? onDismiss;

  @override
  Widget build() {
    final Tint accent = switch (tone) {
      Tone.neutral => Tint.border,
      Tone.primary => Tint.primary,
      Tone.danger => Tint.danger,
      Tone.success => Tint.success,
      Tone.warning => Tint.warning,
    };
    final String? title = this.title;
    final String? action = this.action;
    final VoidCallback? onAction = this.onAction;
    final VoidCallback? onDismiss = this.onDismiss;

    final Widget words = Column(gap: Gap.xs, [
      if (title != null)
        Text(
          title,
          look: TextLook(
            weight: FontWeight.w600,
            // A title in the tone's colour, where the tone has one of its own.
            ink: switch (tone) {
              Tone.danger || Tone.success || Tone.warning => accent,
              Tone.neutral || Tone.primary => null,
            },
          ),
        ),
      Text(text),
    ]);
    final Widget content = action == null || onAction == null
        ? words
        : Column(gap: Gap.sm, [
            words,
            // On the background colour, so it shows as a button against the
            // callout's surface; and as wide as its words.
            Styled(
              style: const Style(hug: true),
              child: Button(
                action,
                kind: ButtonKind.secondary,
                style: const Style(fill: Tint.background, border: Tint.border),
                onTap: onAction,
              ),
            ),
          ]);

    return Meaning(
      // A problem or a warning is said when it appears.
      live: tone == Tone.danger || tone == Tone.warning,
      child: Styled(
        style: Style(fill: Tint.surface, border: accent),
        child: Row(gap: Gap.none, align: CrossAxisAlignment.start, [
          Expanded(
            child: Styled(
              style: const Style(padX: Gap.md, padY: Gap.md),
              child: content,
            ),
          ),
          if (onDismiss != null)
            // In the corner, and still a full touch target.
            Pressable(
              label: strings.close,
              onTap: onDismiss,
              builder: (context, press) => Styled(
                style: const Style(width: 48, height: 48, moveY: 4),
                center: true,
                child: Draw(width: 12, height: 12, label: null, _cross),
              ),
            ),
        ]),
      ),
    );
  }

  static void _cross(Canvas canvas, Size size, Paints paints) {
    final Paint line = paints.stroke(Tint.muted, width: 1.8);
    canvas
      ..drawLine(Offset.zero, Offset(size.width, size.height), line)
      ..drawLine(Offset(size.width, 0), Offset(0, size.height), line);
  }
}
