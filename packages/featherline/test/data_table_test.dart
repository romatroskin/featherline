import 'package:featherline/featherline.dart';
import 'package:flutter/widgets.dart' show Offset, Size;
import 'package:flutter_test/flutter_test.dart';

class const Order(final int id, final String customer, final double total);

const orders = [Order(1, 'Mora', 80), Order(2, 'Abel', 250), Order(3, 'Zoe', 12.5)];

void main() {
  final opened = <int>[];

  Widget table(List<Order> items, {bool taps = true}) => DataTable(
    items,
    label: 'Orders',
    empty: 'No orders yet',
    onTap: taps ? (Order order) => opened.add(order.id) : null,
    columns: [
      DataColumn('Customer', (Order o) => Text(o.customer), sortBy: (Order o) => o.customer),
      DataColumn('Total', (Order o) => Text(formatNumber(o.total)), end: true, sortBy: (Order o) => o.total),
      DataColumn('Number', (Order o) => Text('#${o.id}')),
    ],
  );

  Future<void> open(WidgetTester tester, Widget Function() body, {Size size = const Size(820, 700)}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    opened.clear();
    setLocale('en');
    addTearDown(() => setLocale(null));
    final home = screen('/', () => Page(title: 'Orders', fullWidth: true, [body()]));
    await tester.pumpWidget(App(home: home));
    await tester.pump(const Duration(milliseconds: 400));
  }

  List<String> customers(WidgetTester tester) {
    final names = ['Mora', 'Abel', 'Zoe'];
    names.sort((a, b) => tester.getTopLeft(find.text(a)).dy.compareTo(tester.getTopLeft(find.text(b)).dy));
    return names;
  }

  testWidgets('shows a heading for each column and a row for each item, in the order given', (tester) async {
    await open(tester, () => table(orders));
    expect(find.text('Customer'), findsOneWidget);
    expect(find.text('Total'), findsOneWidget);
    expect(find.text('#2'), findsOneWidget);
    expect(customers(tester), ['Mora', 'Abel', 'Zoe']);
  });

  testWidgets('a column keeps to one line down the table, and an end column is aligned to its end', (tester) async {
    await open(tester, () => table(orders));
    expect(tester.getTopLeft(find.text('Mora')).dx, tester.getTopLeft(find.text('Abel')).dx);
    expect(tester.getTopRight(find.text('80')).dx, tester.getTopRight(find.text('250')).dx);
    expect(tester.getTopLeft(find.text('Mora')).dy, closeTo(tester.getTopLeft(find.text('80')).dy, 1));
  });

  testWidgets('a tap on a heading sorts by it, and a second tap reverses the order', (tester) async {
    await open(tester, () => table(orders));
    await tester.tap(find.text('Customer'));
    await tester.pump();
    expect(customers(tester), ['Abel', 'Mora', 'Zoe']);
    await tester.tap(find.text('Customer'));
    await tester.pump();
    expect(customers(tester), ['Zoe', 'Mora', 'Abel']);

    await tester.tap(find.text('Total'));
    await tester.pump();
    expect(customers(tester), ['Zoe', 'Mora', 'Abel']);
    await tester.tap(find.text('Total'));
    await tester.pump();
    expect(customers(tester), ['Abel', 'Mora', 'Zoe']);
  });

  testWidgets('a tap anywhere on a row opens that item, also after sorting', (tester) async {
    await open(tester, () => table(orders));
    await tester.tap(find.text('250'));
    await tester.tap(find.text('#3'));
    await tester.pump();
    expect(opened, [2, 3]);
    await tester.tap(find.text('Customer'));
    await tester.pump();
    await tester.tap(find.text('Abel'));
    await tester.pump();
    expect(opened, [2, 3, 2]);
  });

  testWidgets('says so when there is nothing to show', (tester) async {
    await open(tester, () => table(const []));
    expect(find.text('Customer'), findsOneWidget);
    expect(find.text('No orders yet'), findsOneWidget);
  });

  testWidgets('scrolls sideways on a narrow screen rather than squeezing', (tester) async {
    await open(
      tester,
      () => DataTable(
        orders,
        label: 'Orders',
        columns: [
          for (final String name in ['Customer', 'Shipping address', 'Payment method', 'Delivery window', 'Placed on'])
            DataColumn(name, (Order o) => Text('$name of ${o.customer}', maxLines: 1)),
        ],
      ),
      size: const Size(360, 640),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Customer of Mora'), findsOneWidget);
    final double before = tester.getTopLeft(find.text('Customer of Mora')).dx;
    await tester.drag(find.text('Customer of Mora'), const Offset(-200, 0));
    await tester.pump();
    expect(tester.getTopLeft(find.text('Customer of Mora')).dx, lessThan(before - 100));
  });

  testWidgets('headings and rows are large enough to tap, readable, and named for a screen reader', (tester) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await open(tester, () => table(orders));
    expect(find.bySemanticsLabel('Orders'), findsOneWidget);
    await tester.tap(find.text('Customer'));
    await tester.pump();
    expect(find.bySemanticsLabel('Customer, Ascending'), findsOneWidget);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    handle.dispose();
  });
}
