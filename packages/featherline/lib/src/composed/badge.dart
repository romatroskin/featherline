import 'package:featherline/featherline.dart';

/// A short label, a count, or a dot: something small that says a thing's
/// state, alone or on the corner of something else.
///
/// ```dart
/// Badge('New')
/// Badge('Overdue', tone: .danger)
/// Badge.count(unread, label: '$unread unread', child: Icon(bell, label: 'Inbox'))
/// Badge.dot(label: 'Online', tone: .success, child: Avatar('Ada Lovelace'))
/// ```
///
/// With a [child], the badge sits on its top corner, at the end of a line.
/// A count of zero shows nothing, and one over 99 shows `99+`.
///
/// A screen reader says [label], or the text when there is none. A dot
/// with no label says nothing: give it one when it means something.
class Badge extends Component {
  /// A label with [text].
  const Badge(String this.text, {super.key, this.tone = Tone.neutral, this.label, this.child}) : _dot = false;

  /// A count. Zero shows nothing; over 99 shows `99+`.
  Badge.count(int count, {super.key, this.tone = Tone.primary, this.label, this.child})
    : text = count <= 0 ? null : (count > 99 ? '99+' : '$count'),
      _dot = false;

  /// A dot, with no words.
  const Badge.dot({super.key, this.tone = Tone.primary, this.label, this.child}) : text = null, _dot = true;

  /// The words shown. Null for a dot, and for a count of zero.
  final String? text;

  /// What the badge is about, which gives its colours.
  final Tone tone;

  /// What a screen reader says, instead of [text].
  final String? label;

  /// What the badge sits on the corner of.
  final Widget? child;

  final bool _dot;

  @override
  Widget build() {
    final String? text = this.text;
    final Widget? child = this.child;
    // Each pair is one the theme is checked for, so the words can be read.
    final (Tint fill, Tint ink, Tint? line) = switch (tone) {
      Tone.neutral => (Tint.surface, Tint.text, Tint.border),
      Tone.primary => (Tint.primary, Tint.onPrimary, null),
      Tone.danger => (Tint.danger, Tint.background, null),
      Tone.success => (Tint.success, Tint.background, null),
      Tone.warning => (Tint.warning, Tint.background, null),
    };
    // On a corner, half over it; alone, as wide as its words also where
    // its parent would stretch it.
    final Style place = child == null ? const Style(hug: true) : const Style(shiftX: 0.5, shiftY: -0.5);

    Widget? mark;
    if (_dot) {
      mark = Styled(style: Style(fill: fill, width: 10, height: 10, radius: 999).merge(place));
    } else if (text != null) {
      mark = Styled(
        style: Style(
          fill: fill,
          border: line,
          radius: 999,
          minWidth: 20,
          minHeight: 20,
          pad: const Edges.symmetric(x: 7, y: 2),
        ).merge(place),
        child: Text(
          text,
          kind: TextKind.caption,
          maxLines: 1,
          align: TextAlign.center,
          look: TextLook(size: 12, weight: FontWeight.w600, ink: ink),
        ),
      );
    }
    if (mark != null) {
      final String? said = label ?? text;
      mark = Meaning(label: said, hidden: said == null, child: mark);
    }
    if (child == null) {
      return mark ?? const SizedBox(width: 0, height: 0);
    }
    if (mark == null) {
      return child;
    }
    // As wide as what it is pinned to, also where its parent stretches it,
    // so the badge stays on that corner.
    return Styled(
      style: const Style(hug: true),
      child: Layers([child, Layer(at: Place.topEnd, child: mark)]),
    );
  }
}
