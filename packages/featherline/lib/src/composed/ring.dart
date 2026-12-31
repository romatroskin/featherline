import 'dart:math' as math;

import 'package:featherline/featherline.dart';

/// A ring that fills as work gets done, with room in its middle.
///
/// ```dart
/// Ring(roasted / total, label: 'Roasting')
/// Ring(0.4, label: 'Roasting', size: 96, child: Text('40%'))
/// Ring(null, label: 'Uploading')                 // how far is not known
/// ```
///
/// A change eases to its new place. With no value a part of the ring
/// travels round, for work whose length is not known; when the device asks
/// for reduced motion it stands still. Screen readers hear [label] and the
/// amount as a percentage.
class Ring extends Component {
  /// A ring filled to [value], between 0 and 1, or travelling when null.
  const Ring(
    this.value, {
    super.key,
    required this.label,
    this.size = 48,
    this.thickness,
    this.tint = Tint.primary,
    this.child,
  });

  /// How much is done, from 0 to 1. Null when that is not known.
  final double? value;

  /// What is in progress, for screen readers.
  final String label;

  /// How wide and tall the ring is.
  final double size;

  /// How thick the ring is. A tenth of [size] when left out.
  final double? thickness;

  /// The colour of the filled part.
  final Tint tint;

  /// What is shown in the middle, such as the amount as text.
  final Widget? child;

  @override
  Widget build() {
    final double? amount = value?.clamp(0, 1).toDouble();
    final double thick = thickness ?? size / 10;
    final Widget? child = this.child;

    Widget ring(double sweep) =>
        Draw(width: size, height: size, label: null, (Canvas canvas, Size size, Paints paints) {
          final Rect circle = (Offset.zero & size).deflate(thick / 2);
          canvas.drawArc(circle, 0, math.pi * 2, false, paints.stroke(Tint.border, width: thick));
          if (sweep > 0) {
            // From the top, the way a clock's hand goes.
            canvas.drawArc(circle, -math.pi / 2, sweep * math.pi * 2, false, paints.stroke(tint, width: thick));
          }
        });

    final Widget drawn = amount == null
        // A quarter of the ring, going round.
        ? Motion(
            steps: const [Pose.rest, Pose(rotate: 360)],
            repeat: true,
            ease: Ease.steady,
            duration: const Duration(milliseconds: 1200),
            child: ring(0.25),
          )
        : Animated(value: amount, builder: ring);

    return Meaning(
      label: label,
      value: amount == null ? null : '${(amount * 100).round()}%',
      child: Styled(
        style: Style(width: size, height: size),
        child: child == null
            ? drawn
            : Layers([
                drawn,
                Layer.fill(
                  child: Styled(
                    fit: true,
                    style: Style(pad: Edges.all(thick * 1.5)),
                    child: child,
                  ),
                ),
              ]),
      ),
    );
  }
}
