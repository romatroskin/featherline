import 'package:featherline/featherline.dart';
import 'package:flutter/widgets.dart' show Size;
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('the Back arrow sits beside the title, not above it, and goes back', (WidgetTester tester) async {
    final detail = screen('/detail', () => Page(title: 'Detail', [const Text('Inside')]));
    final home = screen('/', () => Page(title: 'Home', [Button('Open', onTap: detail.go())]));
    final SemanticsHandle semantics = tester.ensureSemantics();
    await tester.pumpWidget(App(home: home, screens: [detail]));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(BackButton), findsNothing);

    await tester.tap(find.text('Open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    final double arrow = tester.getCenter(find.byType(BackButton)).dy;
    final double title = tester.getCenter(find.text('Detail')).dy;
    expect((arrow - title).abs(), lessThan(4));
    expect(tester.getTopLeft(find.byType(BackButton)).dx, lessThan(tester.getTopLeft(find.text('Detail')).dx));
    // It has no text of its own, so it is named for a screen reader.
    expect(find.semantics.byLabel('Back'), findsOne);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));

    await tester.tap(find.byType(BackButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Home'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    semantics.dispose();
  });

  testWidgets('showEnd scrolls a list to its last item', (WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 600);
    addTearDown(tester.view.reset);
    final lines = paged<String, int>((int? cursor) async => Chunk([for (var i = 1; i <= 60; i++) 'Line $i']));
    final home = screen('/', () => Page(title: 'Lines', [lines.list((String line) => Tile(line))]));
    await tester.pumpWidget(App(home: home));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Line 1'), findsOneWidget);
    expect(find.text('Line 60'), findsNothing);

    lines.mutate((List<String> all) => [...all, 'Just written']);
    lines.showEnd();
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Just written'), findsOneWidget);
    expect(find.text('Line 1'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a list that was never asked for its end stays where it is', (WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 600);
    addTearDown(tester.view.reset);
    final lines = paged<String, int>((int? cursor) async => Chunk([for (var i = 1; i <= 60; i++) 'Row $i']));
    final home = screen('/', () => Page(title: 'Rows', [lines.list((String line) => Tile(line))]));
    await tester.pumpWidget(App(home: home));
    await tester.pump(const Duration(milliseconds: 400));
    lines.mutate((List<String> all) => [...all, 'Added']);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Row 1'), findsOneWidget);
  });
}
