// The app from sign-in to sign-out, on screen.
import 'package:compare_featherline/logic.dart';
import 'package:compare_featherline/samples.dart';
import 'package:compare_featherline/screens.dart';
import 'package:featherline/featherline.dart';
import 'package:flutter/widgets.dart' show EditableText, Size;
import 'package:flutter_test/flutter_test.dart';

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('sign in, filter, open a repository, sign out', (WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    github.use(sample.answer);

    await tester.pumpWidget(
      App(
        title: 'Repositories',
        home: home,
        screens: [signInScreen, repoScreen],
        store: MemoryStore(),
        secrets: MemoryStore(),
      ),
    );
    await settle(tester);

    // Signed out: the sign-in screen, and nothing asked of the server.
    expect(find.text('Token'), findsOneWidget);
    expect(sample.calls, isEmpty);

    await tester.tap(find.text('Sign in').last);
    await settle(tester);
    expect(find.text('Paste your token'), findsOneWidget);

    await tester.enterText(find.byType(EditableText), sampleToken);
    await tester.tap(find.text('Sign in').last);
    await settle(tester);

    expect(find.text('Repositories'), findsOneWidget);
    expect(find.text('featherline'), findsOneWidget);
    expect(find.text('★ 1284'), findsOneWidget);

    await tester.enterText(find.byType(EditableText), 'plu');
    await settle(tester);
    expect(find.text('plume'), findsOneWidget);
    expect(find.text('featherline'), findsNothing);

    await tester.tap(find.text('plume'));
    await settle(tester);
    expect(find.text('A gallery of every screen in every state.'), findsOneWidget);
    expect(sample.calls, contains('GET /repos/puffpuff/plume'));

    await tester.tap(find.byType(BackButton));
    await settle(tester);
    await tester.tap(find.text('Sign out'));
    await settle(tester);
    expect(find.text('Token'), findsOneWidget);
    expect(find.text('plume'), findsNothing);
  });
}
