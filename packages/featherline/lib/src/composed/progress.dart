import 'package:featherline/featherline.dart';

/// A bar that fills as work gets done.
///
/// ```dart
/// Progress(roasted / total, label: 'Roasting')     // 0 to 1
/// Progress(null, label: 'Uploading')               // how far is not known
/// ```
///
/// A change eases to its new place. With no value the bar shows a part
/// that travels along it, for work whose length is not known; when the
/// device asks for reduced motion that part stands still.
///
/// Screen readers hear [label] and the amount as a percentage.
class Progress extends Component {
  /// A bar filled to [value], from 0 to 1, or travelling when it is null.
  const Progress(this.value, {super.key, required this.label, this.height = 6, this.color});

  /// How far along, from 0 to 1. Null when that is not known.
  final double? value;

  /// What is progressing, for screen readers.
  final String label;

  /// How thick the bar is.
  final double height;

  /// The colour of the filled part, instead of the theme's primary.
  final Color? color;

  @override
  Widget build() {
    final double? amount = value?.clamp(0, 1).toDouble();
    final Color? color = this.color;
    final Widget part = Styled(
      style: Style(fill: color == null ? Tint.primary : Tint.color(color), radius: 999, height: height),
    );
    // The part, [share] of the bar wide, from its start: shares of a row.
    Widget filled(double share, Widget part) {
      final int of1000 = (share * 1000).round();
      return Row(gap: Gap.none, [
        if (of1000 > 0) Expanded(flex: of1000, child: part),
        if (of1000 < 1000) Expanded(flex: 1000 - of1000, child: const SizedBox(width: 0, height: 0)),
      ]);
    }

    return Meaning(
      label: label,
      value: amount == null ? null : '${(amount * 100).round()}%',
      child: Styled(
        style: Style(fill: Tint.border, radius: 999, height: height, clip: true),
        child: amount == null
            // A third of the bar, travelling from before its start to past
            // its end.
            ? filled(
                1 / 3,
                Motion(
                  steps: const [Pose(shiftX: -1), Pose(shiftX: 3)],
                  repeat: true,
                  ease: Ease.steady,
                  duration: const Duration(milliseconds: 1200),
                  child: part,
                ),
              )
            : Animated(value: amount, builder: (double shown) => filled(shown, part)),
      ),
    );
  }
}
