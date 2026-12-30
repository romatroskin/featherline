// What a user does, the same on both sides of the comparison: sign in,
// scroll the list to its end and back, open a repository and come back.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/fake_github.dart';

typedef Settle = Future<void> Function(WidgetTester tester);

Future<void> signIn(WidgetTester tester, Settle settle) async {
  await tester.enterText(find.byType(TextFormField), sampleToken);
  await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
  await settle(tester);
  expect(find.text('featherline'), findsOneWidget);
}

Future<void> journey(WidgetTester tester, Settle settle) async {
  final Offset middle = tester.getCenter(find.byType(MaterialApp));
  // Down through the pages.
  for (var i = 0; i < 10; i++) {
    await tester.flingFrom(middle, const Offset(0, -500), 4000);
    await settle(tester);
  }
  // And back to the first row.
  for (var i = 0; i < 30 && find.text('featherline').hitTestable().evaluate().isEmpty; i++) {
    await tester.flingFrom(middle, const Offset(0, 500), 4000);
    await settle(tester);
  }
  // A repository, and back, three times.
  for (var i = 0; i < 3; i++) {
    await tester.tap(find.text('featherline'));
    await settle(tester);
    expect(find.text('A small, declarative layer on top of Flutter.'), findsOneWidget);
    await tester.pageBack();
    await settle(tester);
  }
}
