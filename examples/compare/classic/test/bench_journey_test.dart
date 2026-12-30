// The journey the measurements take, run here without a device, so a
// change that breaks it is seen before somebody sets out to measure.
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../integration_test/bench_app.dart';
import '../integration_test/journey.dart';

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
  testWidgets('the journey: sign in, to the end of the list and back, a repository three times', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});

    await tester.pumpWidget(await benchApp());
    await settle(tester);
    await signIn(tester, settle);
    final List<String> steps = <String>[];
    await journey(tester, settle, mark: steps.add);

    expect(steps.take(2), <String>['down 1', 'down 2']);
    expect(steps, containsAll(<String>['down 10', 'up 1', 'open 3', 'back 3']));

    // Scrolling fetched further pages, and each visit fetched the repository.
    expect(github.calls.where((String call) => call == 'GET /user/repos').length, greaterThan(3));
    expect(github.calls.where((String call) => call == 'GET /repos/puffpuff/featherline'), isNotEmpty);
    expect(find.text('featherline'), findsOneWidget);
  });

  testWidgets('signing in without typing, as a device run does, reaches the list', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});

    await tester.pumpWidget(await benchApp());
    await settle(tester);
    expect(find.text('Token'), findsOneWidget);
    await signInWithoutTyping(tester, settle);
    expect(find.text('featherline'), findsOneWidget);
  });
}
