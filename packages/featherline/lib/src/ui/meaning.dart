import 'package:flutter/widgets.dart';

/// What something is, for those who do not see it: what a screen reader
/// says of a part of a component of your own.
///
/// ```dart
/// Meaning(label: '3 unread', child: dot)          // said as these words, whatever is inside
/// Meaning(label: 'Ada Lovelace', image: true, child: circle)
/// Meaning(hidden: true, child: decoration)        // not said at all
/// Meaning(live: true, child: message)             // said when it appears or changes
/// Meaning(label: 'Roasting', value: '40%', child: bar)
/// ```
///
/// The built-in components say what they are by themselves, and
/// `Pressable`, `Image` and `Draw` take a `label`. This is for the parts
/// in between.
class Meaning extends StatelessWidget {
  /// What [child] is, to a screen reader.
  const Meaning({
    super.key,
    this.label,
    this.value,
    this.selected = false,
    this.image = false,
    this.live = false,
    this.hidden = false,
    this.onRaise,
    this.onLower,
    this.raised,
    this.lowered,
    this.tip,
    this.group = false,
    required this.child,
  });

  /// The words said in place of whatever is inside.
  final String? label;

  /// How much, or which, said after the label: `40%`.
  final String? value;

  /// Whether it is the chosen one of several: a row that is selected.
  final bool selected;

  /// Whether it is a picture.
  final bool image;

  /// Whether it is said when it appears or changes, without being asked.
  final bool live;

  /// Whether it is left unsaid: decoration.
  final bool hidden;

  /// What raises the [value] a step, for a screen reader's own gesture: a
  /// number with buttons to step it. Null where it cannot go higher.
  final VoidCallback? onRaise;

  /// What lowers the [value] a step. Null where it cannot go lower.
  final VoidCallback? onLower;

  /// What the [value] would be a step higher, said by some screen readers
  /// before it is raised. Left out, the value as it is.
  final String? raised;

  /// What the [value] would be a step lower.
  final String? lowered;

  /// A few words that help, said by a screen reader after the name of what
  /// is inside: what a tooltip says.
  final String? tip;

  /// Whether [label] names a group whose parts are still said one by one,
  /// instead of standing in place of them: a list of things to choose.
  final bool group;

  /// What is shown.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (hidden) {
      return ExcludeSemantics(child: child);
    }
    final String? label = this.label;
    if (label == null &&
        value == null &&
        !image &&
        !live &&
        !selected &&
        onRaise == null &&
        onLower == null &&
        tip == null) {
      return child;
    }
    return Semantics(
      label: label,
      value: value,
      selected: selected ? true : null,
      image: image ? true : null,
      liveRegion: live ? true : null,
      onIncrease: onRaise,
      onDecrease: onLower,
      // Flutter wants what it would become wherever there is a value.
      increasedValue: onRaise == null || value == null ? null : (raised ?? value),
      decreasedValue: onLower == null || value == null ? null : (lowered ?? value),
      tooltip: tip,
      container: group,
      explicitChildNodes: group,
      excludeSemantics: label != null && !group,
      child: child,
    );
  }
}
