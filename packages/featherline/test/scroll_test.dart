import 'package:featherline/featherline.dart';
import 'package:flutter/widgets.dart' show Offset, Scrollable, Size;
import 'package:flutter_test/flutter_test.dart';

void main() {
  final List<String> names = <String>[for (var i = 1; i <= 80; i++) 'Order $i'];
  Widget row(String name) => Tile(name);
  Widget card(String name) => Box(style: const Style(fill: .surface, radius: 12), center: true, [Text(name)]);

  Future<void> open(WidgetTester tester, Widget Function() body) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 700);
    addTearDown(tester.view.reset);
    final home = screen('/', () => Page(title: 'Home', [body()]));
    await tester.pumpWidget(App(home: home));
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> scrollBy(WidgetTester tester, double distance) async {
    await tester.drag(find.byType(Scrollable).first, Offset(0, -distance));
    await settle(tester);
  }

  testWidgets('a carousel, a heading and a list scroll together, and the list builds rows as they come', (
    WidgetTester tester,
  ) async {
    await open(
      tester,
      () => Scroll([
        Pager<String>(const ['One', 'Two'], card, label: 'Offers', height: 160),
        const Text('Recent', kind: .heading),
        ListOf<String>(names, row),
      ]),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('One'), findsOneWidget);
    expect(find.text('Recent'), findsOneWidget);
    expect(find.text('Order 1'), findsOneWidget);
    // Far rows are not built until they are near.
    expect(find.text('Order 80'), findsNothing);

    await scrollBy(tester, 600);
    // Everything moved together: the carousel and the heading are gone.
    expect(find.text('Recent'), findsNothing);
    expect(find.text('One'), findsNothing);
    expect(find.text('Order 1'), findsNothing);
  });

  testWidgets('a list that loads page by page loads its next page inside a scroll', (WidgetTester tester) async {
    final orders = paged<String, int>((int? cursor) async {
      final int page = cursor ?? 0;
      return Chunk(names.skip(page * 40).take(40).toList(), next: page == 0 ? 1 : null);
    });
    await open(tester, () => Scroll([const Text('Orders', kind: .heading), orders.list(row)]));
    expect(orders.data!.length, 40);
    await scrollBy(tester, 3000);
    await settle(tester);
    expect(orders.data!.length, 80);
    expect(tester.takeException(), isNull);
  });

  testWidgets('while its list is loading or has failed, the rest of the scroll still shows', (
    WidgetTester tester,
  ) async {
    var fail = true;
    final orders = paged<String, int>((int? cursor) async {
      if (fail) {
        throw StateError('No connection');
      }
      return Chunk(const ['Order 1']);
    });
    await open(tester, () => Scroll([const Text('Orders', kind: .heading), orders.list(row)]));
    await settle(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('Orders'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);

    fail = false;
    await tester.tap(find.text('Try again'));
    await settle(tester);
    expect(find.text('Order 1'), findsOneWidget);
  });

  testWidgets('sections keep their headings at the top inside a scroll', (WidgetTester tester) async {
    final List<String> people = <String>[
      for (final String letter in <String>['A', 'B'])
        for (var i = 1; i <= 25; i++) '$letter person $i',
    ];
    await open(
      tester,
      () => Scroll([const Text('People', kind: .heading), ListOf<String>(people, row, section: (String p) => p[0])]),
    );
    final double before = tester.getRect(find.text('A')).top;
    await scrollBy(tester, 500);
    expect(find.text('People'), findsNothing);
    expect(find.text('A'), findsOneWidget);
    // Pinned at the top of the scroll, above where it started.
    expect(tester.getRect(find.text('A')).top, lessThan(before));
    expect(find.text('A person 1'), findsNothing);
  });

  testWidgets('an empty list says so in its place', (WidgetTester tester) async {
    await open(
      tester,
      () => Scroll([const Text('Orders', kind: .heading), ListOf<String>(const [], row, empty: 'No orders yet')]),
    );
    expect(find.text('No orders yet'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pulling the whole scroll down refreshes', (WidgetTester tester) async {
    var refreshed = 0;
    await open(
      tester,
      () => Scroll(onRefresh: () async => refreshed++, [
        const Text('Orders', kind: .heading),
        ListOf<String>(names, row),
      ]),
    );
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 220));
    await settle(tester);
    expect(refreshed, 1);
  });
}
