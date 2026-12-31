import 'package:flutter/widgets.dart';

import 'tokens.dart';

/// Where in the room there is: a corner, an edge, or the middle.
enum Place {
  /// The top left corner.
  topLeft(Alignment.topLeft),

  /// The middle of the top edge.
  top(Alignment.topCenter),

  /// The top right corner.
  topRight(Alignment.topRight),

  /// The middle of the left edge.
  left(Alignment.centerLeft),

  /// The middle.
  center(Alignment.center),

  /// The middle of the right edge.
  right(Alignment.centerRight),

  /// The bottom left corner.
  bottomLeft(Alignment.bottomLeft),

  /// The middle of the bottom edge.
  bottom(Alignment.bottomCenter),

  /// The bottom right corner.
  bottomRight(Alignment.bottomRight),

  /// The top corner where a line starts: left, where words run left to right.
  topStart(AlignmentDirectional.topStart),

  /// The top corner where a line ends.
  topEnd(AlignmentDirectional.topEnd),

  /// The middle of the edge where a line starts.
  start(AlignmentDirectional.centerStart),

  /// The middle of the edge where a line ends.
  end(AlignmentDirectional.centerEnd),

  /// The bottom corner where a line starts.
  bottomStart(AlignmentDirectional.bottomStart),

  /// The bottom corner where a line ends.
  bottomEnd(AlignmentDirectional.bottomEnd);

  /// A place, with Flutter's name for it.
  const Place(this.alignment);

  /// This place as Flutter's own kind.
  final AlignmentGeometry alignment;
}

/// Things on top of each other: words over a picture, a shade over a card,
/// a mark in a corner.
///
/// ```dart
/// Layers([
///   Image('assets/heron.jpg', label: 'A kite over the sea', height: 220),
///   Layer.fill(child: Box(const [], style: Style(gradient: [Tint.none, Tint.color(Color(0xAA000000))]))),
///   Layer(at: Place.bottomLeft, inset: Gap.md, child: Text('Heron', kind: TextKind.title)),
///   Layer(at: Place.topRight, inset: Gap.sm, child: Badge('New', tone: Tone.primary)),
/// ])
/// ```
///
/// The first child is the base: it is laid out as it would be alone, and
/// the whole is its size. Every other child lies over it, in order, the
/// last on top. Wrap one in a [Layer] to say where it sits; one that is not
/// wrapped sits in the middle.
///
/// To draw something partly outside the base, such as a badge that hangs
/// over a corner, place it at the corner and move it with a `Style`'s
/// `moveX` and `moveY`.
class Layers extends StatelessWidget {
  /// [children] on top of each other, the first giving the size.
  const Layers(this.children, {super.key});

  /// The base, then what lies over it.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final Tokens tokens = TokenTheme.of(context);
    if (children.isEmpty) {
      return const SizedBox.shrink();
    }
    final Widget first = children.first;
    return Stack(
      clipBehavior: Clip.none,
      // The base is laid out as it would be alone, so the whole is its size.
      fit: StackFit.passthrough,
      children: <Widget>[
        // A base that was wrapped in a Layer is still the base.
        first is Layer ? first.child : first,
        for (final Widget child in children.skip(1))
          Positioned.fill(
            child: switch (child) {
              Layer(fill: true) => Padding(padding: EdgeInsets.all(tokens.size(child.inset)), child: child.child),
              Layer() => Padding(
                padding: EdgeInsets.all(tokens.size(child.inset)),
                child: Align(alignment: child.at.alignment, child: child.child),
              ),
              _ => Center(child: child),
            },
          ),
      ],
    );
  }
}

/// Where one child of a [Layers] sits over the base.
///
/// Outside a [Layers] it is only its [child].
class Layer extends StatelessWidget {
  /// [child] at its own size, [at] a corner, an edge or the middle, [inset]
  /// from the edges.
  const Layer({super.key, this.at = Place.center, this.inset = Gap.none, required this.child}) : fill = false;

  /// [child] stretched over the whole base, [inset] from its edges.
  const Layer.fill({super.key, this.inset = Gap.none, required this.child}) : at = Place.center, fill = true;

  /// Where the child sits.
  final Place at;

  /// How far it stays from the edges of the base.
  final Gap inset;

  /// Whether the child covers the whole base.
  final bool fill;

  /// What is laid over the base.
  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}
