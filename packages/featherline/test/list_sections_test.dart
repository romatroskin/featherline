import 'package:featherline/featherline.dart';
import 'package:flutter/widgets.dart' show Offset, Rect, Scrollable, Size;
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Sixty names, twenty under each of three letters.
  final List<String> names = <String>[
    for (final String letter in <String>['A', 'B', 'C'])
      for (var i = 1; i <= 20; i++) '$letter name $i',
  ];
  Widget row(String name) => Tile(name);

  Future<void> open(WidgetTester tester, Widget Function() list) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 700);
    addTearDown(tester.view.reset);
    final home = screen('/', () => Page(title: 'People', [list()]));
    await tester.pumpWidget(App(home: home));
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> scrollBy(WidgetTester tester, double distance) async {
    await tester.drag(find.byType(Scrollable).first, Offset(0, -distance));
    await settle(tester);
  }

  testWidgets('each section has its heading above its first item', (WidgetTester tester) async {
    await open(tester, () => ListOf<String>(names, row, section: (String name) => name[0]));
    expect(find.text('A'), findsOneWidget);
    expect(tester.getRect(find.text('A')).top, lessThan(tester.getRect(find.text('A name 1')).top));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a heading stays at the top while its section scrolls, then the next takes its place', (
    WidgetTester tester,
  ) async {
    await open(tester, () => ListOf<String>(names, row, section: (String name) => name[0]));
    final double top = tester.getRect(find.text('A')).top;

    await scrollBy(tester, 400);
    // The first rows have gone, the heading has not moved.
    expect(find.text('A name 1'), findsNothing);
    expect(tester.getRect(find.text('A')).top, closeTo(top, 1));

    // Far enough to be well inside the second section.
    await scrollBy(tester, 900);
    expect(find.text('A'), findsNothing);
    expect(tester.getRect(find.text('B')).top, closeTo(top, 1));
  });

  testWidgets('headings are headings to a screen reader', (WidgetTester tester) async {
    final SemanticsHandle semantics = tester.ensureSemantics();
    await open(tester, () => ListOf<String>(names, row, section: (String name) => name[0]));
    expect(tester.getSemantics(find.text('A')), isSemantics(isHeader: true));
    await tester.pumpWidget(const SizedBox.shrink());
    semantics.dispose();
  });

  testWidgets('scrolling to an item works across sections', (WidgetTester tester) async {
    final jump = reveal<String>();
    await open(tester, () => ListOf<String>(names, row, section: (String name) => name[0], reveal: jump));
    jump('C name 15');
    await settle(tester);
    final Rect shown = tester.getRect(find.text('C name 15'));
    expect(shown.top >= 0 && shown.bottom <= 700, true);
    expect(find.text('C'), findsOneWidget);
  });

  testWidgets('a heading of your own, and a header above the first section', (WidgetTester tester) async {
    await open(
      tester,
      () => ListOf<String>(
        names,
        row,
        header: const Text('Everyone you know'),
        section: (String name) => name[0],
        sectionHeader: (String name) => Box(style: const Style(fill: .surface), [Text('Letter $name', kind: .caption)]),
      ),
    );
    expect(find.text('Everyone you know'), findsOneWidget);
    expect(find.text('Letter A'), findsOneWidget);
    expect(
      tester.getRect(find.text('Everyone you know')).bottom,
      lessThanOrEqualTo(tester.getRect(find.text('Letter A')).top + 1),
    );
  });

  testWidgets('a list that loads page by page has sections too, and still loads the next page', (
    WidgetTester tester,
  ) async {
    final people = paged<String, int>((int? cursor) async {
      final int page = cursor ?? 0;
      return Chunk(names.skip(page * 30).take(30).toList(), next: page == 0 ? 1 : null);
    });
    await open(tester, () => people.list(row, section: (String name) => name[0]));
    expect(find.text('A'), findsOneWidget);
    expect(people.data!.length, 30);
    await scrollBy(tester, 2000);
    await settle(tester);
    expect(people.data!.length, 60);
  });

  testWidgets('items that are not sorted make a section each time the name changes', (WidgetTester tester) async {
    await open(
      tester,
      () => ListOf<String>(const ['A one', 'B one', 'A two'], row, section: (String name) => name[0]),
    );
    expect(find.text('A'), findsNWidgets(2));
    expect(find.text('B'), findsOneWidget);
  });
}
