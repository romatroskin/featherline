// What a drawing is written as.
import 'dart:math' as math;

import 'package:featherline/core.dart' as core;
import 'package:featherline_html/src/twins.dart';
import 'package:flutter_test/flutter_test.dart';

int _made = 0;

Future<String> written(List<View> children) async {
  final Screen0 only = screen('/draw/${_made++}', () => Page(title: 'T', children));
  return (await settledBody(only.path))!.html;
}

void main() {
  test('a drawing is shapes in the page, in the theme\'s colours, with what it shows said', () async {
    final String html = await written(<View>[
      Draw(width: 48, height: 48, label: 'Half full', (Canvas canvas, Size size, Paints paints) {
        final Rect all = Offset.zero & size;
        canvas.drawOval(all, paints.fill(Tint.surface));
        canvas.drawArc(all, -math.pi / 2, math.pi, true, paints.fill(Tint.primary));
        canvas.drawLine(all.topLeft, all.bottomRight, paints.stroke(Tint.border, width: 3));
      }),
    ]);
    expect(
      html,
      contains('<svg class="fl-draw" viewBox="0 0 48 48" width="48" height="48" role="img" aria-label="Half full">'),
    );
    expect(html, contains('<ellipse cx="24" cy="24" rx="24" ry="24" fill="var(--surface)"/>'));
    // A slice: from the middle, up to the top, round the right side to the bottom, and back.
    expect(html, contains('<path d="M24 24L24 0A24 24 0 0 1 24 48Z" fill="var(--primary)"/>'));
    expect(
      html,
      contains(
        '<line x1="0" y1="0" x2="48" y2="48" fill="none" stroke="var(--border)" stroke-width="3" '
        'stroke-linecap="round" stroke-linejoin="round"/>',
      ),
    );
  });

  test('boxes, round boxes, circles and a ring all the way round', () async {
    final String html = await written(<View>[
      Draw(width: 100, height: 60, label: null, (Canvas canvas, Size size, Paints paints) {
        canvas.drawRect(const Rect.fromLTWH(1, 2, 30, 40), paints.fill(Tint.primary));
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(0, 0, 20, 10), const Radius.circular(4)),
          paints.stroke(Tint.text, width: 1, round: false),
        );
        canvas.drawRRect(
          const RRect.fromRectAndCorners(Rect.fromLTWH(0, 0, 20, 10), topLeft: Radius.circular(5)),
          paints.fill(Tint.danger),
        );
        canvas.drawCircle(size.center(Offset.zero), 7.5, paints.fill(Tint.color(const Color(0x80FF0000))));
        canvas.drawArc(
          Rect.fromCircle(center: const Offset(50, 30), radius: 10),
          0,
          2 * math.pi,
          false,
          paints.stroke(Tint.primary),
        );
      }),
    ]);
    expect(html, contains('aria-hidden="true">'));
    expect(html, contains('<rect x="1" y="2" width="30" height="40" fill="var(--primary)"/>'));
    expect(
      html,
      contains(
        '<rect x="0" y="0" width="20" height="10" rx="4" ry="4" fill="none" stroke="var(--text)" stroke-width="1"/>',
      ),
    );
    expect(html, contains('<path d="M5 0H20V10H0V5A5 5 0 0 1 5 0Z" fill="var(--danger)"/>'));
    expect(html, contains('<circle cx="50" cy="30" r="7.5" fill="#ff000080"/>'));
    expect(html, contains('<path d="M60 30A10 10 0 1 1 40 30A10 10 0 1 1 60 30" fill="none" stroke="var(--primary)"'));
  });

  test('a path is its lines and curves, and the canvas can be moved and turned', () async {
    final String html = await written(<View>[
      Draw(width: 40, height: 40, label: 'A tick', (Canvas canvas, Size size, Paints paints) {
        final Path tick = Path()
          ..moveTo(8, 20)
          ..lineTo(17, 29)
          ..relativeLineTo(15, -18)
          ..quadraticBezierTo(1, 2, 3, 4)
          ..cubicTo(1, 2, 3, 4, 5, 6)
          ..close();
        canvas.drawPath(tick, paints.stroke(Tint.onPrimary, width: 3));
        canvas.save();
        canvas.translate(20, 20);
        canvas.rotate(math.pi / 2);
        canvas.scale(2);
        canvas.drawCircle(Offset.zero, 2, paints.fill(Tint.text));
        canvas.restore();
        canvas.drawCircle(Offset.zero, 1, paints.fill(Tint.text));
      }),
    ]);
    expect(
      html,
      contains(
        '<path d="M8 20L17 29L32 11Q1 2 3 4C1 2 3 4 5 6Z" fill="none" stroke="var(--on-primary)" stroke-width="3"',
      ),
    );
    expect(
      html,
      contains('<circle cx="0" cy="0" r="2" fill="var(--text)" transform="translate(20 20) rotate(90) scale(2 2)"/>'),
    );
    expect(html, contains('<circle cx="0" cy="0" r="1" fill="var(--text)"/>'));
  });

  test('with no size given a drawing is made for one and scaled to the room there is', () async {
    Size? seen;
    final String html = await written(<View>[
      Draw(label: 'Wide', (Canvas canvas, Size size, Paints paints) => seen = size),
      Draw(height: 50, label: 'Square', (Canvas canvas, Size size, Paints paints) {}),
    ]);
    expect(seen, const Size(320, 160));
    expect(
      html,
      contains(
        '<svg class="fl-draw" viewBox="0 0 320 160" style="width:100%;height:auto" role="img" aria-label="Wide">',
      ),
    );
    expect(html, contains('viewBox="0 0 50 50" style="width:100%;height:auto"'));
  });

  test('something that animates is shown where its number is', () async {
    final String html = await written(<View>[
      Animated(value: 0.25, builder: (double shown) => Text('at $shown')),
      Animated.loop(builder: (double round) => Text('round $round')),
    ]);
    expect(html, contains('at 0.25'));
    expect(html, contains('round 0.0'));
  });

  test('on a live page a number eases to where it is sent, frame by frame', () async {
    final List<void Function(double)> asked = <void Function(double)>[];
    nextFrame = asked.add;
    addTearDown(() => nextFrame = null);
    final core.Cell<double> level = core.Cell<double>(0);
    final Screen0 only = screen(
      '/draw/eases',
      () => Page(title: 'T', <View>[
        Animated(
          value: level(),
          duration: const Duration(milliseconds: 200),
          builder: (double shown) => Text('at ${shown.toStringAsFixed(3)}'),
        ),
      ]),
    );
    Future<String> now() async => (await settledBody(only.path, live: true))!.html;
    // First shown where it is asked to be.
    expect(await now(), contains('at 0.000'));
    expect(asked, isEmpty);
    // Sent elsewhere: it sets off from where it is, and asks for a frame.
    level.set(1);
    expect(await now(), contains('at 0.000'));
    expect(asked, hasLength(1));
    asked.removeAt(0)(1000);
    asked.removeAt(0)(1100);
    // Half the time gone, easing out: most of the way there.
    expect(await now(), contains('at 0.750'));
    asked.removeAt(0)(1200);
    expect(await now(), contains('at 1.000'));
    // There: no more frames are asked for.
    expect(asked, isEmpty);
    // With reduced motion it is there at once.
    reducedMotion = true;
    addTearDown(() => reducedMotion = false);
    level.set(0);
    expect(await now(), contains('at 0.000'));
    expect(asked, isEmpty);
  });

  test('on a live page a loop goes round with the frames, and a number eases as it is told to', () async {
    final List<void Function(double)> asked = <void Function(double)>[];
    nextFrame = asked.add;
    addTearDown(() => nextFrame = null);
    final core.Cell<double> level = core.Cell<double>(0);
    final Screen0 only = screen(
      '/draw/round',
      () => Page(title: 'T', <View>[
        Animated.loop(
          period: const Duration(milliseconds: 1200),
          builder: (double round) => Text('round ${round.toStringAsFixed(2)}'),
        ),
        Animated(
          value: level(),
          duration: const Duration(milliseconds: 200),
          ease: Ease.steady,
          builder: (double shown) => Text('steady ${shown.toStringAsFixed(2)}'),
        ),
      ]),
    );
    Future<String> now() async => (await settledBody(only.path, live: true))!.html;
    expect(await now(), contains('round 0.00'));
    // One frame is asked for, however often the page is written meanwhile.
    await now();
    expect(asked, hasLength(1));
    asked.removeAt(0)(1000);
    expect(await now(), contains('round 0.00'));
    asked.removeAt(0)(1300);
    expect(await now(), contains('round 0.25'));
    asked.removeAt(0)(2500);
    // Round again: a quarter of the way through the second round.
    expect(await now(), contains('round 0.25'));
    // At a steady pace, half the time is half the way.
    asked.clear();
    level.set(1);
    await now();
    final void Function(double) ease = asked.removeLast();
    ease(0);
    asked.removeLast()(100);
    expect(await now(), contains('steady 0.50'));
  });

  test('a colour from tokens is written by its name, so it follows light and dark', () async {
    final String html = await written(<View>[
      Styled(
        style: Style(fill: Tint.color(tokens.danger), ink: Tint.color(tokens.onPrimary)),
        child: const Text('Named'),
      ),
    ]);
    expect(html, contains('var(--danger)'));
    expect(html, contains('var(--on-primary)'));
    // Its number is still the light theme's, for what reckons with it.
    expect(tokens.danger.value, Tokens.light.danger.value);
    expect(tokens.size(Gap.md), Tokens.light.size(Gap.md));
  });

  test('the geometry answers as Flutter\'s does', () {
    expect(const Offset(3, 4).distance, 5);
    expect(const Offset(1, 2) + const Offset(3, 4) - const Offset(1, 1), const Offset(3, 5));
    expect(const Size(10, 4).center(Offset.zero), const Offset(5, 2));
    final Rect box = Rect.fromCenter(center: const Offset(10, 10), width: 8, height: 4);
    expect((box.left, box.top, box.right, box.bottom), (6, 8, 14, 12));
    expect(box.deflate(1).size, const Size(6, 2));
    expect(Rect.fromCircle(center: Offset.zero, radius: 2).shortestSide, 4);
  });
}
