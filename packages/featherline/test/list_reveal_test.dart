import 'package:featherline/featherline.dart';
import 'package:flutter/widgets.dart' show Rect, Size;
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Rows of very different heights, so a row's place cannot be worked out
  // from its number.
  final List<int> numbers = <int>[for (var i = 1; i <= 300; i++) i];
  Widget row(int n) =>
      Tile('Row $n', subtitle: n % 7 == 0 ? 'A second line\nand a third, to make this one tall' : null);

  Future<void> open(WidgetTester tester, Screen0 home) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 700);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(App(home: home));
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 60; i++) {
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

  testWidgets('a far row that is not built yet is brought into view', (WidgetTester tester) async {
    final jump = reveal<int>();
    final home = screen('/', () => Page(title: 'Rows', [ListOf<int>(numbers, row, reveal: jump)]));
    await open(tester, home);
    expect(find.text('Row 250'), findsNothing);

    jump(250);
    await settle(tester);
    expect(onScreen(tester, 'Row 250'), true);
    expect(tester.takeException(), isNull);
  });

  testWidgets('and back again to one near the start, then to the end', (WidgetTester tester) async {
    final jump = reveal<int>();
    final home = screen('/', () => Page(title: 'Rows', [ListOf<int>(numbers, row, reveal: jump)]));
    await open(tester, home);
    jump(250);
    await settle(tester);
    jump(12);
    await settle(tester);
    expect(onScreen(tester, 'Row 12'), true);
    jump.end();
    await settle(tester);
    expect(onScreen(tester, 'Row 300'), true);
  });

  testWidgets('asking again for the same row scrolls again', (WidgetTester tester) async {
    final jump = reveal<int>();
    final home = screen('/', () => Page(title: 'Rows', [ListOf<int>(numbers, row, reveal: jump)]));
    await open(tester, home);
    jump(120);
    await settle(tester);
    expect(onScreen(tester, 'Row 120'), true);
    jump(1);
    await settle(tester);
    expect(onScreen(tester, 'Row 120'), false);
    jump(120);
    await settle(tester);
    expect(onScreen(tester, 'Row 120'), true);
  });

  testWidgets('a row already on screen stays put, and one that is not in the list is ignored', (
    WidgetTester tester,
  ) async {
    final jump = reveal<int>();
    final home = screen('/', () => Page(title: 'Rows', [ListOf<int>(numbers, row, reveal: jump)]));
    await open(tester, home);
    jump(9999);
    await settle(tester);
    expect(onScreen(tester, 'Row 1'), true);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a list that loads page by page shows one of its items when asked', (WidgetTester tester) async {
    final lines = paged<int, int>((int? cursor) async => Chunk(numbers));
    final home = screen('/', () => Page(title: 'Lines', [lines.list(row)]));
    await open(tester, home);
    lines.show(180);
    await settle(tester);
    expect(onScreen(tester, 'Row 180'), true);
  });

  testWidgets('a request made before the list was shown is not replayed', (WidgetTester tester) async {
    final jump = reveal<int>();
    jump(200);
    final home = screen('/', () => Page(title: 'Rows', [ListOf<int>(numbers, row, reveal: jump)]));
    await open(tester, home);
    await settle(tester);
    expect(onScreen(tester, 'Row 1'), true);
  });
}
