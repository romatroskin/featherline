import 'package:featherline/featherline.dart';

/// A short hint that appears next to [child]: under the pointer after a
/// moment, when [child] is focused from the keyboard, and on a long press.
///
/// ```dart
/// Tooltip('Share the roast log', child: IconButton(...))
/// ```
///
/// Screen readers are given [message] as the control's hint. A tooltip is
/// for a few words that help; what the user must know belongs on the
/// screen, because a tooltip cannot be reached by a tap.
class Tooltip extends Component {
  /// A hint saying [message] for [child].
  const Tooltip(this.message, {super.key, required this.child, this.side = AnchorSide.above});

  /// What the hint says.
  final String message;

  /// What the hint is about.
  final Widget child;

  /// The side of [child] the hint opens on, when there is room.
  final AnchorSide side;

  /// How long the pointer rests on [child] before the hint appears.
  static const Duration wait = Anchored.wait;

  /// How long the hint stays after a long press.
  static const Duration stay = Anchored.stay;

  // Drawn in the text colour with the background colour for its words, so
  // it stands out from the screen in light and in dark.
  static const Style _hint = Style(
    fill: Tint.text,
    ink: Tint.background,
    radius: 6,
    padX: Gap.sm,
    padY: Gap.xs,
    maxWidth: 240,
  );

  @override
  Widget build() => Anchored.onRest(
    side: side,
    panel: () => Styled(
      style: _hint,
      child: Text(message, kind: TextKind.caption),
    ),
    child: Meaning(tip: message, child: child),
  );
}
