import 'dart:math' as math;

import 'package:featherline/featherline.dart';

/// Something is on its way: an arc that goes round.
///
/// Round wherever it is put: where a parent stretches its children, as a
/// column or a list's header does, it sits in the middle of the room and
/// is not drawn across it. With reduced motion it stands still.
///
/// A screen reader says "Loading", in the app's language, when it appears.
class Spinner extends Component {
  /// A spinner.
  const Spinner({super.key});

  @override
  Widget build() => Meaning(
    label: strings.loading,
    live: true,
    child: Styled(
      style: const Style(),
      center: true,
      child: Motion(
        steps: const [Pose.rest, Pose(rotate: 360)],
        repeat: true,
        ease: Ease.steady,
        duration: const Duration(milliseconds: 900),
        child: Draw(width: 32, height: 32, label: null, _arc),
      ),
    ),
  );

  static void _arc(Canvas canvas, Size size, Paints paints) {
    // Three quarters of a circle.
    canvas.drawArc((Offset.zero & size).deflate(2), 0, 1.5 * math.pi, false, paints.stroke(Tint.primary, width: 3));
  }
}
