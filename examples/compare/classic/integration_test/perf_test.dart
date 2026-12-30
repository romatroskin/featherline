// Frame times over the journey, on a device in profile mode:
// `flutter drive --profile --driver=test_driver/perf_driver.dart
// --target=integration_test/perf_test.dart`.
import 'dart:io' show ProcessInfo;
import 'dart:ui' show FrameTiming;

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'bench_app.dart';
import 'journey.dart';
import 'steps.dart';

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
    // The binding's own watchPerformance also counts garbage collections,
    // for which the app has to connect to its own VM service; on an iPhone
    // that connection is refused. Frame times need no connection.
    final List<FrameTiming> frames = <FrameTiming>[];
    void collect(List<FrameTiming> timings) => frames.addAll(timings);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    // Memory the system counts against the app, engine and all: what a
    // phone's own tools show, and what it ends an app for.
    final int memoryBefore = ProcessInfo.currentRss;
    binding.addTimingsCallback(collect);
    // By default a test on a device draws only the frames the test pumps: a
    // fling then shows as a dozen frames a tenth of a second apart, each
    // building half a screen of rows at once, which no user ever sees. This
    // policy lets the phone draw every frame it would draw for a person.
    binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.benchmarkLive;
    final Steps steps = Steps();
    await journey(tester, settle, mark: steps.mark);
    // The engine hands timings over in batches, a second apart at most.
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    binding.removeTimingsCallback(collect);
    binding.reportData = <String, dynamic>{
      'journey': FrameTimingSummarizer(frames).summary,
      'steps': steps.report(frames),
      'memory': <String, int>{
        'before_journey_bytes': memoryBefore,
        'after_journey_bytes': ProcessInfo.currentRss,
        'most_bytes': ProcessInfo.maxRss,
      },
    };
  });
}
