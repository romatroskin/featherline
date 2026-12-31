import 'package:featherline/featherline.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> open(WidgetTester tester, Widget Function() body) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 700);
    addTearDown(tester.view.reset);
    final home = screen('/', () => Page(title: 'Rows', [body()]));
    await tester.pumpWidget(App(home: home));
    await tester.pump(const Duration(milliseconds: 400));
  }

  group('Tile', () {
    testWidgets('words at either end keep their size, and the title has the room between', (WidgetTester tester) async {
      await open(
        tester,
        () => Tile(
          'Order 1044',
          subtitle: 'Wren, five bags, ground for filter',
          leading: const Text('#'),
          trailing: const Text(r'$88', kind: .caption),
          onTap: () {},
        ),
      );
      // The page keeps 16 at each side: the row runs from 16 to 384.
      expect(tester.getTopLeft(find.text('#')).dx, 16);
      expect(tester.getTopRight(find.text(r'$88')).dx, 384);
      // The title starts after what leads and a gap, and its words have the
      // room up to what trails.
      final double titleLeft = tester.getTopLeft(find.text('Order 1044')).dx;
      expect(titleLeft, closeTo(16 + tester.getSize(find.text('#')).width + 8, 0.5));
      final Rect words = tester.getRect(find.text('Wren, five bags, ground for filter'));
      expect(words.right, greaterThan(300));
      expect(words.right, lessThanOrEqualTo(tester.getTopLeft(find.text(r'$88')).dx - 8));
    });

    testWidgets('with nothing at its ends the words have the whole row', (WidgetTester tester) async {
      await open(tester, () => const Tile('A title alone', subtitle: 'Two bags, whole bean'));
      expect(tester.getTopLeft(find.text('A title alone')).dx, 16);
      expect(tester.getSize(find.byType(Tile)).width, 368);
      expect(tester.getSize(find.byType(Tile)).height, greaterThanOrEqualTo(48));
    });

    testWidgets('a row that is tapped is as tall as a touch target, with its words in the middle', (
      WidgetTester tester,
    ) async {
      await open(tester, () => Tile('Tap me', onTap: () {}));
      final Rect row = tester.getRect(find.byType(Tile));
      expect(row.height, 48);
      expect(tester.getCenter(find.text('Tap me')).dy, closeTo(row.center.dy, 0.5));
    });
  });
}
