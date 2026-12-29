import 'package:featherline/featherline.dart';
import 'package:flutter/widgets.dart' as fl;
import 'package:flutter_test/flutter_test.dart';

Future<void> show(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(
    Preview(
      tokens: Tokens.light,
      child: fl.Padding(
        padding: const fl.EdgeInsets.all(20),
        child: fl.Align(
          alignment: fl.Alignment.topLeft,
          child: fl.SizedBox(width: 360, child: Column([child])),
        ),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  testWidgets('a pressable that is selected tells its builder so', (WidgetTester tester) async {
    final seen = <String, bool>{};
    Widget chip(String label, {bool? selected}) => Pressable(
      label: label,
      selected: selected,
      onTap: () {},
      builder: (context, press) {
        seen[label] = press.selected;
        return Box(press: press, center: true, [Text(label)]);
      },
    );
    await show(
      tester,
      Row(wrap: true, [chip('Chosen', selected: true), chip('Not chosen', selected: false), chip('Plain')]),
    );
    expect(seen, <String, bool>{'Chosen': true, 'Not chosen': false, 'Plain': false});
  });

  testWidgets('a selected row is drawn wider than the row, and its words stay in line', (WidgetTester tester) async {
    await show(
      tester,
      Column([
        Tile('Order 1042', subtitle: 'Two bags', selected: true, onTap: () {}),
        Tile('Order 1043', subtitle: 'One bag', onTap: () {}),
      ]),
    );
    final fl.Rect row = tester.getRect(find.byType(Tile).first);
    final fl.Rect highlight = tester.getRect(
      find.descendant(of: find.byType(Tile).first, matching: find.byType(fl.DecoratedBox)).first,
    );
    expect(highlight.left, row.left - 8);
    expect(highlight.right, row.right + 8);
    expect(highlight.height, row.height);
    // The words of both rows start at the same place.
    expect(tester.getTopLeft(find.text('Order 1042')).dx, tester.getTopLeft(find.text('Order 1043')).dx);
    expect(tester.getTopLeft(find.text('Order 1042')).dx, row.left);
  });

  testWidgets('a row with padding of its own is drawn at its own width', (WidgetTester tester) async {
    await show(
      tester,
      Tile(
        'Order 1042',
        selected: true,
        style: const Style(fill: .surface, padX: .md),
        onTap: () {},
      ),
    );
    final fl.Rect row = tester.getRect(find.byType(Tile));
    final fl.Rect card = tester.getRect(
      find.descendant(of: find.byType(Tile), matching: find.byType(fl.DecoratedBox)).first,
    );
    expect(card.left, row.left);
    expect(card.right, row.right);
    expect(tester.getTopLeft(find.text('Order 1042')).dx, row.left + 16);
  });
}
