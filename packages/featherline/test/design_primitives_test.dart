import 'package:featherline/featherline.dart';
import 'package:flutter/widgets.dart'
    show
        Alignment,
        AnimatedContainer,
        BackdropFilter,
        BorderRadius,
        BoxDecoration,
        Clip,
        ClipRRect,
        Matrix4,
        Positioned;
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> open(WidgetTester tester, Widget Function() body) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 700);
    addTearDown(tester.view.reset);
    final home = screen('/', () => Page(title: 'Design', [body()]));
    await tester.pumpWidget(App(home: home));
    await tester.pump(const Duration(milliseconds: 400));
  }

  List<AnimatedContainer> containersOf(WidgetTester tester, Finder inside) => tester
      .widgetList<AnimatedContainer>(find.descendant(of: inside, matching: find.byType(AnimatedContainer)))
      .toList();

  group('Style', () {
    testWidgets('gives each corner its own radius', (WidgetTester tester) async {
      await open(tester, () => const Box([Text('Sheet')], style: Style(corners: Corners.top(20))));
      final decoration = containersOf(tester, find.byType(Box)).single.decoration! as BoxDecoration;
      expect(decoration.borderRadius, const Corners(topLeft: 20, topRight: 20).borderRadius);
      expect(decoration.borderRadius, isNot(BorderRadius.circular(20)));
    });

    testWidgets('cuts what is inside to the shape when asked', (WidgetTester tester) async {
      await open(
        tester,
        () => const Column([
          Box([Text('Cut')], style: Style(clip: true)),
          Box([Text('Not cut')]),
        ]),
      );
      expect(containersOf(tester, find.byType(Box).first).single.clipBehavior, Clip.antiAlias);
      expect(containersOf(tester, find.byType(Box).last).single.clipBehavior, Clip.none);
    });

    testWidgets('blurs what is behind, inside the shape', (WidgetTester tester) async {
      await open(tester, () => const Box([Text('Glass')], style: Style(blur: 12, radius: 24)));
      expect(find.descendant(of: find.byType(Box), matching: find.byType(BackdropFilter)), findsOneWidget);
      final clip = tester.widget<ClipRRect>(find.descendant(of: find.byType(Box), matching: find.byType(ClipRRect)));
      expect(clip.borderRadius, BorderRadius.circular(24));
    });

    testWidgets('turns, scales and moves without taking other room', (WidgetTester tester) async {
      await open(
        tester,
        () => const Column([
          Box([Text('Same')]),
          Box([Text('Same')], style: Style(rotate: 90, scale: 2, moveX: 10, moveY: -4)),
        ]),
      );
      // A look that never moves has nothing added for it.
      expect(containersOf(tester, find.byType(Box).first), hasLength(1));
      final outer = containersOf(tester, find.byType(Box).last).first;
      expect(outer.transformAlignment, Alignment.center);
      final Matrix4 matrix = outer.transform!;
      expect(matrix.getTranslation().x, closeTo(10, 0.001));
      expect(matrix.getTranslation().y, closeTo(-4, 0.001));
      // A quarter turn at twice the size: x goes to y, doubled.
      expect(matrix.entry(1, 0), closeTo(2, 0.001));
      expect(matrix.entry(0, 0), closeTo(0, 0.001));
      // The room it takes is as without the turn.
      expect(tester.getSize(find.byType(Box).last).width, tester.getSize(find.byType(Box).first).width);
    });

    testWidgets('a look that moves only when pressed is the same element in both states', (WidgetTester tester) async {
      const Style look = Style(fill: .surface, pressed: Style(scale: 0.9));
      expect(look.moves, isTrue);
      expect(const Style(fill: .surface).moves, isFalse);
      await open(tester, () => const Box([Text('Press me')], style: look));
      final outer = containersOf(tester, find.byType(Box)).first;
      expect(outer.transform, Matrix4.identity());
    });

    test('merging keeps what the look over it does not say', () {
      const Style under = Style(corners: Corners.top(8), rotate: 5, blur: 4, clip: true);
      final Style merged = under.merge(const Style(scale: 1.1, moveX: 2));
      expect(merged.corners, const Corners.top(8));
      expect((merged.rotate, merged.scale, merged.moveX, merged.blur, merged.clip), (5, 1.1, 2, 4, true));
    });
  });

  group('Layers', () {
    testWidgets('is the size of its first child, with the others over it', (WidgetTester tester) async {
      await open(
        tester,
        () => const Row([
          Layers([
            SizedBox(width: 200, height: 120),
            Layer(at: Place.bottomLeft, child: Text('Low')),
            Layer(at: Place.topRight, child: Text('High')),
            Text('Middle'),
          ]),
        ]),
      );
      final Rect base = tester.getRect(find.byType(Layers));
      expect(base.size, const Size(200, 120));
      expect(tester.getBottomLeft(find.text('Low')), base.bottomLeft);
      expect(tester.getTopRight(find.text('High')), base.topRight);
      expect(tester.getCenter(find.text('Middle')), base.center);
    });

    testWidgets('keeps a layer in from the edges, and stretches one that fills', (WidgetTester tester) async {
      await open(
        tester,
        () => const Row([
          Layers([
            SizedBox(width: 200, height: 120),
            Layer.fill(inset: Gap.sm, child: Box([])),
            Layer(at: Place.topLeft, inset: Gap.md, child: Text('In')),
          ]),
        ]),
      );
      final Rect base = tester.getRect(find.byType(Layers));
      expect(tester.getRect(find.byType(Box)), base.deflate(8));
      expect(tester.getTopLeft(find.text('In')), base.topLeft + const Offset(16, 16));
      expect(find.byType(Positioned), findsNWidgets(2));
    });

    testWidgets('a Layer outside Layers is only its child', (WidgetTester tester) async {
      await open(tester, () => const Layer(at: Place.bottom, child: Text('Alone')));
      expect(find.text('Alone'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a base that fills the width is filled, and the layers follow it', (WidgetTester tester) async {
      await open(
        tester,
        () => const Layers([
          Box([Text('Base')]),
          Layer(at: Place.right, child: Text('End')),
        ]),
      );
      final Rect base = tester.getRect(find.byType(Box));
      expect(tester.getRect(find.byType(Layers)), base);
      expect(base.width, greaterThan(300));
      expect(tester.getCenter(find.text('End')).dy, base.center.dy);
      expect(tester.getTopRight(find.text('End')).dx, base.right);
    });
  });
}
