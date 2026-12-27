import 'package:flutter/widgets.dart';

import 'tokens.dart';

/// The small marks components draw themselves, without an icon font.
enum MarkKind {
  /// A chevron pointing down, as on a field that opens a list.
  down,

  /// A chevron pointing back, as on the Back arrow.
  back,

  /// A chevron pointing forward.
  forward,

  /// A tick, as beside the chosen option.
  tick,
}

/// A small drawn mark: an arrow or a tick. Featherline ships no icon font.
class Mark extends StatelessWidget {
  /// A mark of [kind], [size] wide and tall.
  const Mark(this.kind, {super.key, this.size = 14, this.color});

  /// Which mark to draw.
  final MarkKind kind;

  /// The width and height in logical pixels.
  final double size;

  /// Defaults to the muted colour, or the primary one for a tick.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final Tokens tokens = TokenTheme.of(context);
    final bool rtl = Directionality.of(context) == TextDirection.rtl;
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size.square(size),
        painter: _MarkPainter(switch (kind) {
          MarkKind.back => rtl ? MarkKind.forward : MarkKind.back,
          MarkKind.forward => rtl ? MarkKind.back : MarkKind.forward,
          final MarkKind other => other,
        }, color ?? (kind == MarkKind.tick ? tokens.primary : tokens.muted)),
      ),
    );
  }
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter(this.kind, this.color);

  final MarkKind kind;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final Path path = Path();
    switch (kind) {
      case MarkKind.down:
        path
          ..moveTo(w * 0.15, h * 0.35)
          ..lineTo(w * 0.5, h * 0.7)
          ..lineTo(w * 0.85, h * 0.35);
      case MarkKind.back:
        path
          ..moveTo(w * 0.65, h * 0.15)
          ..lineTo(w * 0.3, h * 0.5)
          ..lineTo(w * 0.65, h * 0.85);
      case MarkKind.forward:
        path
          ..moveTo(w * 0.35, h * 0.15)
          ..lineTo(w * 0.7, h * 0.5)
          ..lineTo(w * 0.35, h * 0.85);
      case MarkKind.tick:
        path
          ..moveTo(w * 0.12, h * 0.55)
          ..lineTo(w * 0.4, h * 0.82)
          ..lineTo(w * 0.9, h * 0.22);
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_MarkPainter old) => old.kind != kind || old.color != color;
}
