/// The app's own components, built from Featherline's pieces.
library;

import 'package:featherline/featherline.dart';

import 'github/models.dart';
import 'icons.dart';
import 'texts.dart';

/// A round picture of a user.
class Avatar extends Component {
  const Avatar(this.url, {super.key, this.size = 28});

  final String url;
  final double size;

  @override
  Widget build() => Image(url, label: null, width: size, height: size, radius: size / 2);
}

/// A small rounded label in a fixed colour, with text that stays readable on
/// it.
class Pill extends Component {
  const Pill(this.text, this.color, {super.key});

  final String text;
  final Color color;

  /// The text colour that reads best on [color].
  static Color inkOn(Color color) =>
      color.computeLuminance() > 0.45 ? const Color(0xFF1F2328) : const Color(0xFFFFFFFF);

  @override
  Widget build() => Box(
    padding: .none,
    style: Style(fill: Tint.color(color), ink: Tint.color(inkOn(color)), radius: 999, padX: .sm, padY: .xs),
    [Text(text, kind: .caption)],
  );
}

/// Whether an issue is open or closed.
class StatePill extends Component {
  const StatePill(this.issue, {super.key});

  final Issue issue;

  @override
  Widget build() =>
      Pill(issue.isOpen ? texts().open : texts().closed, issue.isOpen ? _openGreen : _closedPurple);
}

/// A GitHub label in its own colour.
class LabelPill extends Component {
  const LabelPill(this.label, {super.key});

  final Label label;

  @override
  Widget build() => Pill(label.name, Color(0xFF000000 | (int.tryParse(label.color, radix: 16) ?? 0x808080)));
}

const Color _openGreen = Color(0xFF1A7F37);
const Color _closedPurple = Color(0xFF8250DF);

/// The icon of an issue or pull request, in the colour of its state.
class IssueIcon extends Component {
  const IssueIcon(this.issue, {super.key});

  final Issue issue;

  @override
  Widget build() => Icon(
    issue.isPull ? AppIcons.pullRequest : AppIcons.issue,
    size: 20,
    color: issue.isOpen ? _openGreen : _closedPurple,
  );
}

/// The dot that marks something unread. Takes the same room when it is not
/// shown, so rows line up.
class UnreadDot extends Component {
  const UnreadDot(this.unread, {super.key});

  final bool unread;

  @override
  Widget build() => Box(
    padding: .none,
    style: Style(fill: unread ? .primary : .none, radius: 999),
    const [SizedBox(width: 10, height: 10)],
  );
}

/// A row of choices where one is picked, like a segmented control. Bound to
/// a piece of state.
class Segments<T> extends Component {
  const Segments(this.value, {super.key, required this.label, required this.options});

  final Cell<T> value;

  /// What screen readers announce for the group.
  final String label;

  /// Every option with the text to show for it.
  final Map<T, String> options;

  @override
  Widget build() {
    final T chosen = value();
    return Row([
      // Equal shares of the width, so a longer language still fits.
      for (final MapEntry<T, String> option in options.entries)
        Expanded(
          child: Pressable(
            label: '$label: ${option.value}',
            onTap: () => value.set(option.key),
            builder: (context, press) => Box(
              padding: .none,
              press: press.copyWith(selected: option.key == chosen),
              style: const Style(
                fill: .surface,
                radius: 999,
                padX: .sm,
                padY: .sm,
                selected: Style(fill: .primary, ink: .onPrimary),
              ),
              center: true,
              [Text(option.value, maxLines: 1)],
            ),
          ),
        ),
    ]);
  }
}
