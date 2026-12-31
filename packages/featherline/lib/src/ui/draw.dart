import 'package:flutter/widgets.dart' hide Column, Icon, Image, Page, Row, Text;

import 'style.dart';
import 'tokens.dart';

/// Paints in the theme's colours, for a [Draw].
///
/// ```dart
/// canvas.drawCircle(center, 20, paints.fill(.primary));
/// canvas.drawLine(a, b, paints.stroke(.border, width: 2));
/// ```
class Paints {
  /// Paints for [tokens].
  const Paints(this.tokens);

  /// The theme in effect where the drawing is.
  final Tokens tokens;

  /// The colour [tint] stands for in this theme. Clear for [Tint.none].
  Color color(Tint tint) => tint.of(tokens) ?? const Color(0x00000000);

  /// A paint that fills a shape with [tint].
  Paint fill(Tint tint) => Paint()
    ..style = PaintingStyle.fill
    ..color = color(tint);

  /// A paint that draws a line or an outline in [tint], [width] thick, with
  /// rounded ends unless [round] is false.
  Paint stroke(Tint tint, {double width = 2, bool round = true}) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = round ? StrokeCap.round : StrokeCap.butt
    ..strokeJoin = round ? StrokeJoin.round : StrokeJoin.miter
    ..color = color(tint);
}

/// A drawing of your own, in the theme's colours.
///
/// ```dart
/// Draw(
///   width: 48,
///   height: 48,
///   label: 'Half full',
///   (Canvas canvas, Size size, Paints paints) {
///     final Rect all = Offset.zero & size;
///     canvas.drawOval(all, paints.fill(.surface));
///     canvas.drawArc(all, -math.pi / 2, math.pi, true, paints.fill(.primary));
///   },
/// )
/// ```
///
/// The drawing is made again when the theme changes, so it follows light
/// and dark with nothing written for it, and it never draws outside its
/// own box. [label] is what a screen reader says; pass null for a drawing
/// that is decoration.
///
/// This is what [Ring] is made of.
class Draw extends StatelessWidget {
  /// A drawing made by [paint], [width] by [height].
  const Draw(this.paint, {super.key, required this.label, this.width, this.height});

  /// Draws on the canvas, in a box of the given size, with paints in the
  /// theme's colours.
  final void Function(Canvas canvas, Size size, Paints paints) paint;

  /// What a screen reader says. Null for decoration, which it skips.
  final String? label;

  /// The width of the drawing. As wide as it can be when left out.
  final double? width;

  /// The height of the drawing. As tall as it can be when left out.
  final double? height;

  @override
  Widget build(BuildContext context) {
    final String? label = this.label;
    final Widget drawing = SizedBox(
      width: width,
      height: height,
      child: ClipRect(child: CustomPaint(painter: _DrawPainter(paint, Paints(TokenTheme.of(context))))),
    );
    return label == null
        ? ExcludeSemantics(child: drawing)
        : Semantics(image: true, label: label, excludeSemantics: true, child: drawing);
  }
}

class _DrawPainter extends CustomPainter {
  const _DrawPainter(this.paintOn, this.paints);

  final void Function(Canvas canvas, Size size, Paints paints) paintOn;
  final Paints paints;

  @override
  void paint(Canvas canvas, Size size) => paintOn(canvas, size, paints);

  // What a drawing depends on is in the function that draws it, which
  // cannot be compared, so it is drawn again whenever it is rebuilt.
  @override
  bool shouldRepaint(_DrawPainter old) => true;
}
