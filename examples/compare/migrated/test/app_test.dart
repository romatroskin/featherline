// The app from sign-in to sign-out, on screen.
import 'package:compare_migrated/api.dart';
import 'package:compare_migrated/main.dart';
import 'package:compare_migrated/repos.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_github.dart';

/// Lets the network stand-in answer, then draws what changed. The client
/// does its work outside the test's own clock, so each round first gives it
/// real time.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('sign in, filter, open a repository, sign out', (WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final github = FakeGitHub();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(preferences),
          httpClientAdapterProvider.overrideWithValue(github),
        ],
        child: const RepositoriesApp(),
      ),
    );
    await settle(tester);

    // Signed out: the sign-in screen, and nothing asked of the server.
    expect(find.text('Token'), findsOneWidget);
    expect(github.calls, isEmpty);

    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await settle(tester);
    expect(find.text('Paste your token'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), sampleToken);
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await settle(tester);

    expect(find.text('Repositories'), findsOneWidget);
    expect(find.text('featherline'), findsOneWidget);
    expect(find.text('★ 1284'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextField, 'Filter'), 'plu');
    await settle(tester);
    expect(find.text('plume'), findsOneWidget);
    expect(find.text('featherline'), findsNothing);

    await tester.tap(find.text('plume'));
    await settle(tester);
    expect(find.text('A gallery of every screen in every state.'), findsOneWidget);
    expect(github.calls, contains('GET /repos/puffpuff/plume'));

    await tester.pageBack();
    await settle(tester);
    await tester.tap(find.text('Sign out'));
    await settle(tester);
    expect(find.text('Token'), findsOneWidget);
    expect(find.text('plume'), findsNothing);
  });
}
