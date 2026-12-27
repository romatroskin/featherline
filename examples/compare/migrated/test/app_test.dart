// The app from sign-in to sign-out, on screen.
import 'package:compare_migrated/github/client.dart';
import 'package:compare_migrated/github/sample_server.dart';
import 'package:compare_migrated/main.dart';
import 'package:featherline/featherline.dart';
import 'package:flutter/widgets.dart' show EditableText, Size;
import 'package:flutter_test/flutter_test.dart';

/// Lets the stand-in answer, then draws what changed.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
  }
}

void main() {
  testWidgets('sign in, filter, open a repository, sign out', (WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    github.use(answer);
    resetSampleServer();

    await tester.pumpWidget(
      App(
        title: 'Repositories',
        home: allScreens.first as Screen0,
        screens: allScreens.skip(1).toList(),
        store: MemoryStore(),
        secrets: MemoryStore(),
      ),
    );
    await settle(tester);

    // Signed out: the sign-in screen, and nothing asked of the server.
    expect(find.text('Token'), findsOneWidget);
    expect(sample.calls, isEmpty);

    await tester.tap(find.text('Sign in'));
    await settle(tester);
    expect(find.text('Paste your token'), findsOneWidget);

    await tester.enterText(find.byType(EditableText), sampleToken);
    await tester.tap(find.text('Sign in'));
    await settle(tester);

    expect(find.text('Repositories'), findsOneWidget);
    expect(find.text('featherline'), findsOneWidget);
    expect(find.text('★ 1284'), findsOneWidget);

    // The filter is the only field on this screen.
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

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
