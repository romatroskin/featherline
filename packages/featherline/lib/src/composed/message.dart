import 'package:featherline/featherline.dart';

/// A centred message for empty and error states, with an optional action.
///
/// ```dart
/// Message('No orders yet', detail: 'Orders you place show here.')
/// Message('Could not load', action: 'Try again', onAction: orders.reload)
/// ```
///
/// It takes the room left in its `Page` or `Column`, sits in the middle of
/// it, and scrolls when it is taller than that room.
class Message extends Component implements Fills {
  /// A centred message showing [text], with an optional button.
  const Message(this.text, {super.key, this.detail, this.action, this.onAction})
    : assert((action == null) == (onAction == null), 'Give both action and onAction, or neither.');

  /// The main line.
  final String text;

  /// A second, smaller line with more to say.
  final String? detail;

  /// The words on the button, when there is one.
  final String? action;

  /// What the button does.
  final VoidCallback? onAction;

  @override
  Widget build() {
    final String? detail = this.detail;
    final String? action = this.action;
    final Widget words = Column(gap: Gap.sm, align: CrossAxisAlignment.center, [
      Text(text, kind: TextKind.heading, align: TextAlign.center),
      if (detail != null) Text(detail, kind: TextKind.caption, align: TextAlign.center),
    ]);
    return Scroll(center: true, [
      Styled(
        style: const Style(padX: Gap.lg, padY: Gap.lg),
        child: action == null
            ? words
            : Column(gap: Gap.md, align: CrossAxisAlignment.center, [
                words,
                Button(action, onTap: onAction, kind: ButtonKind.secondary),
              ]),
      ),
    ]);
  }
}
