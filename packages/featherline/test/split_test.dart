import 'package:featherline/featherline.dart';
import 'package:flutter/widgets.dart' show Size, SizedBox;
import 'package:flutter_test/flutter_test.dart';

void main() {
  final item = screenOf<int>(
    '/items/:id',
    (id) => Page(title: 'Item $id', [Text('Body of $id'), Button('Close', onTap: back)]),
  );
  final list = screen(
    '/',
    () => Page(title: 'Items', [
      for (final id in [1, 2])
        Tile('Row $id', onTap: item.go(id), selected: item.shown() == id),
    ]),
    detail: item,
  );

  Future<void> pumpAt(WidgetTester tester, Size size) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(App(home: list, screens: [item]));
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('on a wide screen the detail shows beside the list', (WidgetTester tester) async {
    final Journal journal = openJournal();
    await pumpAt(tester, const Size(1000, 700));
    expect(find.text('Nothing selected'), findsOneWidget);
    expect(item.shown(), isNull);

    await tester.tap(find.text('Row 2'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Body of 2'), findsOneWidget);
    expect(find.text('Row 1'), findsOneWidget);
    expect(find.byType(BackButton), findsNothing);
    expect(item.shown(), 2);
    // The list is on the left, the detail on the right.
    expect(
      tester.getTopLeft(find.text('Body of 2')).dx,
      greaterThan(tester.getTopRight(find.text('Row 1')).dx),
    );

    // back() closes the detail and leaves the list where it was.
    await tester.tap(find.text('Close'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Body of 2'), findsNothing);
    expect(find.text('Nothing selected'), findsOneWidget);
    expect(find.text('Row 1'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    journal.rollback();
  });

  testWidgets('on a phone the same code opens the detail on top', (WidgetTester tester) async {
    final Journal journal = openJournal();
    await pumpAt(tester, const Size(390, 844));
    expect(find.text('Nothing selected'), findsNothing);

    await tester.tap(find.text('Row 1'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Body of 1'), findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget);
    expect(find.text('Row 2'), findsNothing);
    expect(item.shown(), isNull);

    await tester.tap(find.byType(BackButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Row 2'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    journal.rollback();
  });

  testWidgets('a row built by ListOf follows the item shown beside the list', (
    WidgetTester tester,
  ) async {
    final Journal journal = openJournal();
    final detail = screenOf<int>('/rows/:id', (id) => Page(title: 'Row $id', [Text('Body $id')]));
    final rows = screen(
      '/',
      () => Page(title: 'Rows', [
        ListOf([1, 2, 3], (int id) => Tile('Row $id', onTap: detail.go(id), selected: detail.shown() == id)),
      ]),
      detail: detail,
    );
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1000, 700);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(App(home: rows, screens: [detail]));
    await tester.pump(const Duration(milliseconds: 400));

    bool selected(int id) => tester.widget<Tile>(find.widgetWithText(Tile, 'Row $id')).selected;
    expect(selected(2), isFalse);

    await tester.tap(find.text('Row 2'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(selected(2), isTrue);
    expect(selected(1), isFalse);

    await tester.tap(find.text('Row 3'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(selected(3), isTrue);
    expect(selected(2), isFalse);

    await tester.pumpWidget(const SizedBox.shrink());
    journal.rollback();
  });
}
