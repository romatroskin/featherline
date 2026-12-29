import 'dart:async';

import 'package:featherline/featherline.dart';
import 'package:flutter/widgets.dart' as fl;
import 'package:flutter_test/flutter_test.dart';

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('what is above a list stays while the list loads', (WidgetTester tester) async {
    final answer = Completer<Chunk<String>>();
    final feed = paged<String, int>((int? cursor) => answer.future);
    await tester.pumpWidget(
      App(
        home: screen(
          '/',
          () => Page(title: 'Issue', [
            feed.list((String s) => Tile(s), header: const Text('Input loses focus'), empty: 'No comments'),
          ]),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Input loses focus'), findsOneWidget);
    expect(find.byType(Spinner), findsOneWidget);
    // The spinner is where the rows will be: under the header.
    expect(
      tester.getTopLeft(find.byType(Spinner)).dy,
      greaterThan(tester.getBottomLeft(find.text('Input loses focus')).dy),
    );

    answer.complete(const Chunk<String>(['First comment']));
    await settle(tester);
    expect(find.text('Input loses focus'), findsOneWidget);
    expect(find.text('First comment'), findsOneWidget);
    expect(find.byType(Spinner), findsNothing);
    feed.dispose();
  });

  testWidgets('it stays when the list has failed, with a way to try again under it', (WidgetTester tester) async {
    var fail = true;
    final feed = paged<String, int>((int? cursor) async {
      if (fail) {
        throw StateError('down');
      }
      return const Chunk<String>(['First comment']);
    });
    await tester.pumpWidget(
      App(
        home: screen(
          '/',
          () => Page(title: 'Issue', [feed.list((String s) => Tile(s), header: const Text('Input loses focus'))]),
        ),
      ),
    );
    await settle(tester);
    expect(find.text('Input loses focus'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);

    fail = false;
    await tester.tap(find.text('Try again'));
    await settle(tester);
    expect(find.text('Input loses focus'), findsOneWidget);
    expect(find.text('First comment'), findsOneWidget);
    feed.dispose();
  });

  testWidgets('a spinner stays round where its parent stretches it', (WidgetTester tester) async {
    await tester.pumpWidget(
      const Preview(
        tokens: Tokens.light,
        // A column's children are as wide as the column.
        child: Column([Spinner(), Text('Loading the issue')]),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    final Size drawn = tester.getSize(find.descendant(of: find.byType(Spinner), matching: find.byType(fl.CustomPaint)));
    expect(drawn, const Size(32, 32));
    // In the middle of the width it was given.
    final double middle = tester.getCenter(find.byType(fl.CustomPaint).first).dx;
    expect(middle, closeTo(tester.getCenter(find.byType(Column)).dx, 1));
  });

  testWidgets('a list with nothing above it loads as before, with the spinner in the middle', (
    WidgetTester tester,
  ) async {
    final answer = Completer<Chunk<String>>();
    final feed = paged<String, int>((int? cursor) => answer.future);
    await tester.pumpWidget(App(home: screen('/', () => Page(title: 'Feed', [feed.list((String s) => Tile(s))]))));
    await tester.pump(const Duration(milliseconds: 300));
    final double middle = tester.getCenter(find.byType(Spinner)).dy;
    expect(middle, greaterThan(250));
    answer.complete(const Chunk<String>([]));
    await settle(tester);
    feed.dispose();
  });
}
