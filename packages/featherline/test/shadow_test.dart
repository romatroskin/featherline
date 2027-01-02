import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:featherline/featherline.dart';
import 'package:flutter/widgets.dart'
    show BoxDecoration, Canvas, Color, ImageConfiguration, Offset, Paint, Rect, Size, TextDirection;
import 'package:flutter_test/flutter_test.dart';

/// [box] painted 120 by 40 at (40, 30) on a white sheet 200 by 120: the
/// colour of the sheet at a point, as 0xRRGGBB.
Future<int Function(int x, int y)> painted(WidgetTester tester, BoxDecoration box) async {
  final ui.PictureRecorder recorder = ui.PictureRecorder();
  final Canvas canvas = Canvas(recorder);
  canvas.drawRect(const Rect.fromLTWH(0, 0, 200, 120), Paint()..color = const Color(0xFFFFFFFF));
  box.createBoxPainter().paint(
    canvas,
    const Offset(40, 30),
    const ImageConfiguration(size: Size(120, 40), textDirection: TextDirection.ltr),
  );
  final ByteData bytes = (await tester.runAsync<ByteData?>(() async {
    final ui.Image image = await recorder.endRecording().toImage(200, 120);
    return image.toByteData();
  }))!;
  return (int x, int y) => bytes.getUint32((y * 200 + x) * 4) >> 8;
}

void main() {
  const int white = 0xFFFFFF;

  testWidgets('a shadow lies around a box that can be seen through, not under it', (WidgetTester tester) async {
    final int Function(int, int) at = await painted(
      tester,
      decorationOf(const Style(shadow: 8, radius: 4), Tokens.light),
    );
    expect(at(100, 50), white, reason: 'the middle of the box is as clear as the sheet');
    expect(at(45, 35), white, reason: 'and so is it near its corner');
    expect(at(100, 72), isNot(white), reason: 'below the box lies its shadow');
    expect(at(100, 110), white, reason: 'which ends');
  });

  testWidgets('a box with a fill is as it was: its fill in the middle, its shadow around', (WidgetTester tester) async {
    final int Function(int, int) at = await painted(
      tester,
      decorationOf(const Style(fill: Tint.primary, shadow: 8, radius: 4), Tokens.light),
    );
    expect(at(100, 50), Tokens.light.primary.toARGB32() & 0xFFFFFF);
    expect(at(100, 72), isNot(white));
  });

  testWidgets('shadows given one by one are cut the same way', (WidgetTester tester) async {
    final int Function(int, int) at = await painted(
      tester,
      decorationOf(const Style(shadows: <Shade>[Shade(10, y: 6), Shade(2, y: 1)]), Tokens.light),
    );
    expect(at(100, 50), white);
    expect(at(100, 73), isNot(white));
  });
}
