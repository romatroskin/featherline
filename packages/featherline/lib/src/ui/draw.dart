import 'dart:math' as math;

import 'package:flutter/widgets.dart' hide Column, Icon, Image, Page, Row, Text;

import 'motion.dart';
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
class Ring extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final double? amount = value?.clamp(0, 1).toDouble();
    final double thick = thickness ?? size / 10;
    final Widget? child = this.child;

    Widget ring(double from, double sweep) =>
        Draw(width: size, height: size, label: null, (Canvas canvas, Size size, Paints paints) {
          final Rect circle = (Offset.zero & size).deflate(thick / 2);
          canvas.drawArc(circle, 0, math.pi * 2, false, paints.stroke(Tint.border, width: thick));
          if (sweep > 0) {
            // From the top, the way a clock's hand goes.
            canvas.drawArc(
              circle,
              -math.pi / 2 + from * math.pi * 2,
              sweep * math.pi * 2,
              false,
              paints.stroke(tint, width: thick),
            );
          }
        });

    final Widget drawn = amount == null
        // A quarter of the ring, going round.
        ? Animated.loop(builder: (double round) => ring(round, 0.25))
        : Animated(value: amount, builder: (double shown) => ring(0, shown));

    return Semantics(
      label: label,
      value: amount == null ? null : '${(amount * 100).round()}%',
      child: SizedBox.square(
        dimension: size,
        child: child == null
            ? drawn
            : Stack(
                alignment: Alignment.center,
                children: <Widget>[
                  drawn,
                  Padding(
                    padding: EdgeInsets.all(thick * 1.5),
                    child: FittedBox(fit: BoxFit.scaleDown, child: child),
                  ),
                ],
              ),
      ),
    );
  }
}
