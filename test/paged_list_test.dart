import 'package:flutter/widgets.dart' show Scrollable;
import 'package:flutter_test/flutter_test.dart';
import 'package:featherline/featherline.dart';

void main() {
  testWidgets('a paged list loads more near its end and starts over when pulled', (
    WidgetTester tester,
  ) async {
    final calls = <int>[];
    final feed = paged((int? cursor) async {
      final page = cursor ?? 1;
      calls.add(page);
      return Chunk(
        [for (var i = 0; i < 20; i++) 'Item $page-$i'],
        next: page < 3 ? page + 1 : null,
      );
    });
    final home = screen('/', () => Page(title: 'Feed', [feed.list((String s) => Tile(s))]));

    await tester.pumpWidget(App(home: home));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Item 1-0'), findsOneWidget);
    expect(calls, [1]);

    // Scrolling to the end of the first page loads the second.
    final Finder scroller = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(find.text('Item 1-19'), 300, scrollable: scroller);
    await tester.pump();
    await tester.pump();
    expect(calls, [1, 2]);
    await tester.scrollUntilVisible(find.text('Item 2-0'), 300, scrollable: scroller);
    expect(find.text('Item 2-0'), findsOneWidget);

    // Pulling down past the top starts over from the first page.
    await tester.drag(scroller, const Offset(0, 6000));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(calls.sublist(0, 3), [1, 2, 1]);
    expect(find.text('Item 1-0'), findsOneWidget);
    expect(find.text('Item 2-0'), findsNothing);

    feed.dispose();
  });
}
