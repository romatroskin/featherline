import 'package:featherline/featherline.dart';

/// A quiet shape that stands in for content that is still loading.
///
/// ```dart
/// Skeleton(height: 120)                 // a picture or a card
/// Skeleton(width: 48, height: 48, radius: 24)   // an avatar
/// Skeleton.text(lines: 3)               // a paragraph
/// ```
///
/// It fades gently in and out to show that something is on its way, and
/// stands still when the device asks for reduced motion. Screen readers
/// skip it; say that the content is loading once, around the skeletons.
class Skeleton extends Component {
  /// A block, [height] tall, and [width] wide or as wide as it can be.
  const Skeleton({super.key, this.width, this.height = 16, this.radius}) : lines = 1;

  /// Lines of text, the last one shorter.
  const Skeleton.text({super.key, this.lines = 3}) : width = null, height = 14, radius = 4;

  /// The width of the block. As wide as it can be when left out.
  final double? width;

  /// The height of the block, or of each line.
  final double height;

  /// How round the corners are, instead of the theme's.
  final double? radius;

  /// How many lines.
  final int lines;

  @override
  Widget build() {
    // A column stretches its children; a block with a width of its own
    // keeps it, and one without takes what there is.
    final Widget block = Styled(
      style: Style(fill: Tint.border, radius: radius, width: width, height: height, hug: width != null),
    );
    final Widget shape = lines <= 1
        ? block
        : Column(gap: Gap.sm, [
            for (int i = 0; i < lines; i++)
              // The last line is six tenths as long.
              if (i == lines - 1)
                Row(gap: Gap.none, [
                  Expanded(flex: 6, child: block),
                  const Expanded(flex: 4, child: SizedBox(width: 0, height: 0)),
                ])
              else
                block,
          ]);
    return Meaning(
      hidden: true,
      // From full strength down to half and back, once a round.
      child: Motion(
        steps: const [Pose.rest, Pose(opacity: 0.5), Pose.rest],
        repeat: true,
        ease: Ease.smooth,
        duration: const Duration(milliseconds: 1200),
        child: shape,
      ),
    );
  }
}
