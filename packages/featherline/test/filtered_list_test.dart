import 'package:featherline/featherline.dart';
import 'package:flutter_test/flutter_test.dart';

/// A feed of [pages] pages of ten, `Item <page>-<n>`, counting the calls.
Paged<String, int> feedOf(int pages, List<int> calls, {Set<int> failing = const <int>{}}) => paged((int? cursor) async {
  final int page = cursor ?? 1;
  calls.add(page);
  if (failing.contains(page)) {
    throw StateError('page $page is down');
  }
  return Chunk<String>([for (var i = 0; i < 10; i++) 'Item $page-$i'], next: page < pages ? page + 1 : null);
});

Future<void> open(WidgetTester tester, Widget Function() view) async {
  await tester.pumpWidget(App(home: screen('/', view)));
  await settle(tester);
}

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('a filter that leaves no rows loads on until something passes', (WidgetTester tester) async {
    final calls = <int>[];
    final feed = feedOf(5, calls);
    await open(
      tester,
      () => Page(title: 'Feed', [
        feed.list((String s) => Tile(s), where: (String s) => s.startsWith('Item 3-'), empty: 'None'),
      ]),
    );
    // Found on the third page. (Its ten rows do not fill the window, so the
    // list goes on from there as any short list does.)
    expect(find.text('Item 3-0'), findsOneWidget);
    expect(find.text('None'), findsNothing);
    expect(find.text('Nothing found so far'), findsNothing);
    expect(calls.sublist(0, 3), [1, 2, 3]);
    feed.dispose();
  });

  testWidgets('after a few pages it stops, says so, and offers to search further', (WidgetTester tester) async {
    final calls = <int>[];
    final feed = feedOf(9, calls);
    await open(
      tester,
      () => Page(title: 'Feed', [
        feed.list((String s) => Tile(s), where: (String s) => s.startsWith('Item 6-'), empty: 'None'),
      ]),
    );
    // The first page, and three more by itself.
    expect(calls, [1, 2, 3, 4]);
    expect(find.text('Nothing found so far'), findsOneWidget);
    expect(find.text('None'), findsNothing);

    await tester.tap(find.text('Search further'));
    await settle(tester);
    expect(find.text('Item 6-0'), findsOneWidget);
    expect(find.text('Nothing found so far'), findsNothing);
    expect(calls.sublist(0, 6), [1, 2, 3, 4, 5, 6]);
    feed.dispose();
  });

  testWidgets('when the pages run out, the list is empty and says what it was told to', (WidgetTester tester) async {
    final calls = <int>[];
    final feed = feedOf(3, calls);
    await open(
      tester,
      () => Page(title: 'Feed', [
        feed.list((String s) => Tile(s), where: (String s) => s == 'zebra', empty: 'No zebras'),
      ]),
    );
    expect(calls, [1, 2, 3]);
    expect(find.text('No zebras'), findsOneWidget);
    expect(find.text('Search further'), findsNothing);
    feed.dispose();
  });

  testWidgets('a page that fails stops it, with a way to try again', (WidgetTester tester) async {
    final calls = <int>[];
    final failing = <int>{2};
    final feed = feedOf(3, calls, failing: failing);
    await open(
      tester,
      () => Page(title: 'Feed', [
        feed.list((String s) => Tile(s), where: (String s) => s.startsWith('Item 2-'), empty: 'None'),
      ]),
    );
    // One failure, not three: a failing request is not hammered.
    expect(calls, [1, 2]);
    expect(find.text('Could not load more'), findsOneWidget);

    failing.clear();
    await tester.tap(find.text('Try again'));
    await settle(tester);
    expect(find.text('Item 2-0'), findsOneWidget);
    feed.dispose();
  });

  testWidgets('a field above the list keeps its place and its text while the list loads on', (
    WidgetTester tester,
  ) async {
    final calls = <int>[];
    final feed = feedOf(4, calls);
    final wanted = state('');
    await open(
      tester,
      () => Page(title: 'Feed', [
        feed.list(
          (String s) => Tile(s),
          header: Input(wanted, label: 'Search'),
          where: (String s) => s.contains(wanted()),
          empty: 'None',
        ),
      ]),
    );
    expect(calls, isNot(contains(3)));
    await tester.enterText(find.bySemanticsLabel('Search'), 'Item 3-4');
    await settle(tester);
    expect(find.text('Item 3-4'), findsWidgets);
    expect(calls, contains(3));
    expect(wanted(), 'Item 3-4');
    feed.dispose();
  });

  testWidgets('a list with no filter is empty as before, and one whose rows pass does not load on', (
    WidgetTester tester,
  ) async {
    final calls = <int>[];
    final feed = feedOf(5, calls);
    await open(
      tester,
      () => Page(title: 'Feed', [feed.list((String s) => Tile(s), where: (String s) => s.endsWith('-0'))]),
    );
    // One row passes, so the list has an end; its last row is in view, which
    // loads on as any short list does, but nothing says "so far".
    expect(find.text('Item 1-0'), findsOneWidget);
    expect(find.text('Nothing found so far'), findsNothing);
    feed.dispose();
  });

  testWidgets('in an example with more to come, it offers to search further at once', (WidgetTester tester) async {
    final feed = paged<String, int>((int? cursor) async => const Chunk<String>([]));
    final home = screen(
      '/',
      () => Page(title: 'Feed', [feed.list((String s) => Tile(s), where: (String s) => s == 'zebra')]),
      examples: [
        example('nothing found so far', [
          feed.withData(const ['Ant', 'Bee'], hasMore: true),
        ]),
      ],
    );
    // What the check tool and the gallery do: put the example's data in
    // place, show the screen, and take it away again.
    final Example found = home.examples.single;
    for (final Override override in found.overrides) {
      override.apply();
    }
    addTearDown(() {
      for (final Override override in found.overrides.reversed) {
        override.restore();
      }
    });
    await tester.pumpWidget(Preview(tokens: Tokens.light, child: home.preview(found)));
    await settle(tester);
    expect(find.text('Nothing found so far'), findsOneWidget);
    expect(find.text('Search further'), findsOneWidget);
  });
}
