// The app from sign-in to sign-out, on screen.
import 'package:compare_classic/api.dart';
import 'package:compare_classic/main.dart';
import 'package:compare_classic/repos.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_github.dart';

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
    await tester.pumpAndSettle();

    // Signed out: the sign-in screen, and nothing asked of the server.
    expect(find.text('Token'), findsOneWidget);
    expect(github.calls, isEmpty);

    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Paste your token'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), sampleToken);
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Repositories'), findsOneWidget);
    expect(find.text('featherline'), findsOneWidget);
    expect(find.text('★ 1284'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'plu');
    await tester.pumpAndSettle();
    expect(find.text('plume'), findsOneWidget);
    expect(find.text('featherline'), findsNothing);

    await tester.tap(find.text('plume'));
    await tester.pumpAndSettle();
    expect(find.text('A gallery of every screen in every state.'), findsOneWidget);
    expect(github.calls, contains('GET /repos/puffpuff/plume'));

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    expect(find.text('Token'), findsOneWidget);
    expect(find.text('plume'), findsNothing);
  });
}
