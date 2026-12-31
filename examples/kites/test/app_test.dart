// The same screens as the website's, drawn by Flutter.
import 'package:featherline/featherline.dart';
import 'package:flutter/widgets.dart' show EditableText;
import 'package:flutter_test/flutter_test.dart';

import 'package:kites_example/parts.dart';
import 'package:kites_example/screens.dart';
import 'package:kites_example/server.dart';
import 'package:kites_example/theme.dart';

void main() {
  testWidgets('the screens written for both are an app here', (WidgetTester tester) async {
    shop.use(server.answer);
    await tester.pumpWidget(App(home: home, light: lightTheme, dark: darkTheme));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Kites'), findsOneWidget);
    expect(find.text('Heron'), findsOneWidget);
    expect(find.text('A stunt kite with two lines'), findsOneWidget);

    await tester.tap(find.text('Heron'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('A light-wind delta, 2.1 m'), findsOneWidget);
    expect(find.textContaining('Keep the bridle dry', findRichText: true), findsOneWidget);
    // The title came with the kite.
    expect(find.text('Heron'), findsOneWidget);
  });

  testWidgets('the filter and the form are the same code too', (WidgetTester tester) async {
    shop.use(server.answer);
    filter.set('');
    await tester.pumpWidget(App(home: home, light: lightTheme, dark: darkTheme));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.enterText(find.byType(EditableText), 'sled');
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Wren'), findsOneWidget);
    expect(find.text('Heron'), findsNothing);

    // The switch narrows the list too.
    await tester.enterText(find.byType(EditableText), '');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byType(Switch));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Heron'), findsOneWidget);
    expect(find.text('Wren'), findsNothing);
    await tester.tap(find.byType(Switch));
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.text('Ask about a kite'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    // Sent empty: the rules say what is missing, and nothing is posted.
    final int before = asked;
    await tester.tap(find.text('Send'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Your address, so we can answer'), findsOneWidget);
    expect(asked, before);

    await tester.enterText(find.byType(EditableText).first, 'ada@example.com');
    await tester.enterText(find.byType(EditableText).last, 'Does the Heron fly in rain?');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('Send'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Sent. We answer within a day.'), findsOneWidget);
    expect(asked, before + 1);
  });

  testWidgets('a list that comes a page at a time', (WidgetTester tester) async {
    shop.use(server.answer);
    await tester.pumpWidget(App(home: reviewsScreen));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Ada'), findsOneWidget);
    expect(find.text('My daughter flew the Wren on her own at four.'), findsOneWidget);
  });

  testWidgets('one of each component is a screen here without a complaint', (WidgetTester tester) async {
    await tester.pumpWidget(App(home: parts, light: lightTheme, dark: darkTheme));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('One of each'), findsOneWidget);
    expect(find.text('Payment failed'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
