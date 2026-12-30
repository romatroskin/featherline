// What a user does, the same on both sides of the comparison: sign in,
// scroll the list to its end and back, open a repository and come back.
import 'dart:async';

import 'package:compare_classic/auth.dart';
import 'package:compare_classic/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/fake_github.dart';

typedef Settle = Future<void> Function(WidgetTester tester);

/// Waits, a settle at a time, until [finder] finds something. A phone's
/// own storage and its first frames take as long as they take, so a fixed
/// wait that is enough in a test is not always enough on a device. When it
/// never comes, the failure says what the screen showed instead.
Future<void> until(WidgetTester tester, Finder finder, Settle settle) async {
  for (var i = 0; i < 40 && finder.evaluate().isEmpty; i++) {
    await settle(tester);
  }
  if (finder.evaluate().isEmpty) {
    final Iterable<String> shown = find
        .byType(RichText)
        .evaluate()
        .map((Element element) => (element.widget as RichText).text.toPlainText())
        .where((String text) => text.trim().isNotEmpty);
    fail('Waited for $finder and it never came. On the screen: ${shown.take(30).join(' | ')}');
  }
}

Future<void> signIn(WidgetTester tester, Settle settle) async {
  await tester.enterText(find.byType(TextFormField), sampleToken);
  await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
  await until(tester, find.text('featherline'), settle);
}

/// Signs in without the keyboard, for a run on a device: there the words a
/// test types do not always reach the field (the phone has to hand the app
/// its keyboard, and a system alert in front is enough to keep it). Signing
/// in is before the part that is measured, so how it is done changes no
/// number.
Future<void> signInWithoutTyping(WidgetTester tester, Settle settle) async {
  final ProviderContainer container = ProviderScope.containerOf(tester.element(find.byType(RepositoriesApp)));
  unawaited(container.read(authProvider.notifier).signIn(sampleToken));
  await until(tester, find.text('featherline'), settle);
}

/// [mark] is told the name of each step as it starts: `down 3`, `up 1`,
/// `open 2`, `back 2`.
Future<void> journey(WidgetTester tester, Settle settle, {void Function(String step)? mark}) async {
  final Offset middle = tester.getCenter(find.byType(MaterialApp));
  // Down through the pages.
  for (var i = 0; i < 10; i++) {
    mark?.call('down ${i + 1}');
    await tester.flingFrom(middle, const Offset(0, -500), 4000);
    await settle(tester);
  }
  // And back to the first row.
  for (var i = 0; i < 30 && find.text('featherline').hitTestable().evaluate().isEmpty; i++) {
    mark?.call('up ${i + 1}');
    await tester.flingFrom(middle, const Offset(0, 500), 4000);
    await settle(tester);
  }
  // A repository, and back, three times.
  for (var i = 0; i < 3; i++) {
    mark?.call('open ${i + 1}');
    await tester.tap(find.text('featherline'));
    // The row shows the same description, so the way back is what says the
    // repository's screen is up.
    await settle(tester);
    await until(tester, find.byType(BackButton), settle);
    expect(find.text('A small, declarative layer on top of Flutter.'), findsWidgets);
    mark?.call('back ${i + 1}');
    await tester.pageBack();
    await settle(tester);
    await until(tester, find.text('featherline').hitTestable(), settle);
  }
}
