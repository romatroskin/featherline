// Frame times over the journey, on a device in profile mode:
// `flutter drive --profile --driver=test_driver/perf_driver.dart
// --target=integration_test/perf_test.dart`.
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'bench_app.dart';
import 'journey.dart';

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
}

void main() {
  final IntegrationTestWidgetsFlutterBinding binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('scroll the list and open a repository', (WidgetTester tester) async {
    await tester.pumpWidget(await benchApp());
    // An earlier run on this device may have left it signed in.
    await until(tester, find.textContaining(RegExp(r'^(Token|featherline)$')), settle);
    if (find.text('Token').evaluate().isNotEmpty) {
      await signInWithoutTyping(tester, settle);
    }
    await binding.watchPerformance(() => journey(tester, settle), reportKey: 'journey');
  });
}
