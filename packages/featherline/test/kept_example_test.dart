import 'dart:async';

import 'package:featherline/featherline.dart';
import 'package:flutter_test/flutter_test.dart';

/// State a screen makes for itself.
class Weather implements Disposable {
  // Never answers by itself, like a slow server.
  final Resource<String> now = resource(() => Completer<String>().future);

  @override
  void dispose() => now.dispose();
}

void main() {
  Widget weatherView() {
    final Weather weather = keep('weather', Weather.new);
    return Page(title: 'Weather', [weather.now.view((String text) => Text(text))]);
  }

  final Screen0 home = screen(
    '/',
    weatherView,
    examples: [
      example('sunny', [
        kept<Weather>('weather', (w) => [w.now.withData('Sunny, 24 degrees')]),
      ]),
      example('failed', [
        kept<Weather>('weather', (w) => [w.now.failing('No connection')]),
      ]),
      example('untouched'),
    ],
  );

  Future<void> show(WidgetTester tester, Example example) async {
    for (final Override override in example.overrides) {
      override.apply();
    }
    await tester.pumpWidget(Preview(tokens: Tokens.light, child: home.preview(example)));
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> close(WidgetTester tester, Example example) async {
    await tester.pumpWidget(const SizedBox.shrink());
    for (final Override override in example.overrides.reversed) {
      override.restore();
    }
  }

  testWidgets('an example puts state the screen makes for itself into the state it names', (WidgetTester tester) async {
    final Example sunny = home.examples[0];
    await show(tester, sunny);
    expect(find.text('Sunny, 24 degrees'), findsOneWidget);
    await close(tester, sunny);

    final Example failed = home.examples[1];
    await show(tester, failed);
    expect(find.textContaining('No connection'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    await close(tester, failed);
  });

  testWidgets('and the next example starts clean', (WidgetTester tester) async {
    final Example sunny = home.examples[0];
    await show(tester, sunny);
    await close(tester, sunny);

    final Example untouched = home.examples[2];
    await show(tester, untouched);
    expect(find.text('Sunny, 24 degrees'), findsNothing);
    expect(find.byType(Spinner), findsOneWidget);
    await close(tester, untouched);
  });

  testWidgets('something kept under the name but of another type is left alone', (WidgetTester tester) async {
    final Example wrong = example('wrong type', [kept<int>('weather', (int n) => [])]);
    await show(tester, wrong);
    expect(tester.takeException(), isNull);
    expect(find.byType(Spinner), findsOneWidget);
    await close(tester, wrong);
  });
}
