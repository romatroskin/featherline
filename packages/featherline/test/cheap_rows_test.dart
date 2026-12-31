// What a list builds most is kept cheap: a row of words builds nothing that
// animates and nothing that has to be built again while it is laid out.
// These tests hold that, so that it does not come back unnoticed.
import 'package:featherline/featherline.dart';
import 'package:flutter/widgets.dart' as fl;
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

  Finder within(Type outer, Type inner) => find.descendant(of: find.byType(outer), matching: find.byType(inner));

  testWidgets('a tile builds nothing that animates, and nothing built during layout', (WidgetTester tester) async {
    await open(
      tester,
      () => Column([
        Tile('Order 1042', subtitle: 'Kestrel, two bags', onTap: () {}),
        const Tile('Order 1043', subtitle: 'Heron, one bag'),
        Tile('Order 1044', leading: const Text('#'), trailing: const Text(r'$88'), onTap: () {}),
      ]),
    );
    expect(within(Tile, fl.AnimatedContainer), findsNothing);
    expect(within(Tile, fl.AnimatedOpacity), findsNothing);
    expect(within(Tile, fl.LayoutBuilder), findsNothing);
    // With nothing at its ends a tile is one row, not a row in a row.
    Finder rowsIn(int tile) => find.descendant(
      of: find.byType(Tile).at(tile),
      matching: find.byWidgetPredicate((fl.Widget w) => w is fl.Flex && w.direction == Axis.horizontal),
    );
    expect(rowsIn(0), findsOneWidget);
    expect(rowsIn(2), findsNWidgets(2));
    // The space between children is the row's own: nothing is built for it.
    expect(within(Tile, fl.SizedBox), findsNothing);
  });

  testWidgets('a pressed tile still fades, and comes back', (WidgetTester tester) async {
    int taps = 0;
    await open(tester, () => Tile('Order 1042', onTap: () => taps++));
    double showing() => tester.widget<fl.FadeTransition>(within(Tile, fl.FadeTransition).first).opacity.value;
    expect(showing(), 1);
    final TestGesture finger = await tester.startGesture(tester.getCenter(find.text('Order 1042')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(showing(), closeTo(0.6, 0.001));
    await finger.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(showing(), 1);
    expect(taps, 1);
  });

  testWidgets('a control that is switched off is dimmed from the start', (WidgetTester tester) async {
    await open(tester, () => const Button('Locked', onTap: null));
    expect(tester.widget<fl.FadeTransition>(within(Button, fl.FadeTransition).first).opacity.value, 0.45);
  });

  testWidgets('a look that is only room and measures is drawn with nothing that animates', (WidgetTester tester) async {
    await open(
      tester,
      () => Column([
        Styled(
          style: const Style(padX: Gap.md, padY: Gap.sm, minHeight: 60, maxWidth: 200),
          child: const Text('Only room'),
        ),
        Styled(
          style: const Style(padX: Gap.md, fill: Tint.surface),
          child: const Text('Painted'),
        ),
      ]),
    );
    expect(find.ancestor(of: find.text('Only room'), matching: find.byType(fl.AnimatedContainer)), findsNothing);
    expect(find.ancestor(of: find.text('Painted'), matching: find.byType(fl.AnimatedContainer)), findsOneWidget);
    // The room and the measures are still there.
    final Rect room = tester.getRect(
      find.ancestor(of: find.text('Only room'), matching: find.byType(fl.ConstrainedBox)).first,
    );
    expect(room.height, 60);
    expect(tester.getTopLeft(find.text('Only room')).dx - room.left, 16);
  });

  testWidgets('a row fills its width where it has one, and hugs its children where it has none', (
    WidgetTester tester,
  ) async {
    await open(
      tester,
      () => Column([
        // Wrapped, the words keep their own width, and the spacer has the rest.
        const Row([Styled(child: Text('Start')), Spacer(), Styled(child: Text('End'))]),
        Tile('In a tile', trailing: Row([const Text('one'), const Text('two')])),
        const Row([Text('A long line of words in a row that has a width to wrap in, which it does when it has to.')]),
      ]),
    );
    expect(tester.takeException(), isNull);
    expect(tester.getTopLeft(find.text('Start')).dx, 16);
    expect(tester.getTopRight(find.text('End')).dx, 384);
    // At a tile's end a row has no width given: as wide as its words.
    expect(tester.getTopRight(find.text('two')).dx, 384);
    expect(tester.getTopLeft(find.text('one')).dx, greaterThan(250));
    // Words in a row with a width wrap inside it.
    expect(tester.getSize(find.textContaining('A long line')).height, greaterThan(30));
    expect(tester.getRect(find.textContaining('A long line')).right, lessThanOrEqualTo(384));
  });
}
