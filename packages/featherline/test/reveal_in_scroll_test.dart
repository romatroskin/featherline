import 'package:featherline/featherline.dart';
import 'package:flutter/widgets.dart' show Rect, Size;
import 'package:flutter_test/flutter_test.dart';

void main() {
  final List<int> numbers = <int>[for (var i = 1; i <= 200; i++) i];
  Widget row(int n) => Tile('Row $n', subtitle: n % 7 == 0 ? 'A second line\nand a third' : null);

  Future<void> open(WidgetTester tester, Widget Function() body) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 700);
    addTearDown(tester.view.reset);
    final home = screen('/', () => Page(title: 'Home', [body()]));
    await tester.pumpWidget(App(home: home));
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 80; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  bool onScreen(WidgetTester tester, String text) {
    if (find.text(text).evaluate().isEmpty) {
      return false;
    }
    final Rect rect = tester.getRect(find.text(text));
    return rect.top >= 0 && rect.bottom <= 700;
  }

  testWidgets('a far row of a list inside a scroll is brought into view', (WidgetTester tester) async {
    final jump = reveal<int>();
    await open(
      tester,
      () => Scroll([
        const Text('Recent', kind: .heading),
        ListOf<int>(numbers, row, reveal: jump),
        const Text('The end'),
      ]),
    );
    jump(150);
    await settle(tester);
    expect(onScreen(tester, 'Row 150'), true);
    jump(4);
    await settle(tester);
    expect(onScreen(tester, 'Row 4'), true);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the end of the list is its last row, even with something after it', (WidgetTester tester) async {
    final jump = reveal<int>();
    await open(
      tester,
      () => Scroll([ListOf<int>(numbers, row, reveal: jump), const Text('The end')]),
    );
    jump.end();
    await settle(tester);
    expect(onScreen(tester, 'Row 200'), true);
  });

  testWidgets('a list that starts far below the screen is found', (WidgetTester tester) async {
    final jump = reveal<int>();
    await open(
      tester,
      () => Scroll([
        // Much taller than the screen, so none of the list's rows are built.
        for (var i = 1; i <= 30; i++) Text('Paragraph $i of a long introduction\nwith a second line'),
        ListOf<int>(numbers, row, reveal: jump),
      ]),
    );
    expect(find.text('Row 1'), findsNothing);
    jump(40);
    await settle(tester);
    // ignore: avoid_print
    print('DBG found=${find.text('Row 40').evaluate().length} rect=${find.text('Row 40').evaluate().isEmpty ? null : tester.getRect(find.text('Row 40'))}');
    expect(onScreen(tester, 'Row 40'), true);
  });

  testWidgets('a list that loads page by page shows an item inside a scroll', (WidgetTester tester) async {
    final lines = paged<int, int>((int? cursor) async => Chunk(numbers));
    await open(tester, () => Scroll([const Text('Lines', kind: .heading), lines.list(row)]));
    lines.show(120);
    await settle(tester);
    expect(onScreen(tester, 'Row 120'), true);
    lines.showEnd();
    await settle(tester);
    expect(onScreen(tester, 'Row 200'), true);
  });
}
