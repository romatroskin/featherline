import 'package:featherline/featherline.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final home = screen('/', () => Page(title: 'Home', [const Text('Hello')]));

  testWidgets('on a light theme the clock and battery are drawn dark', (WidgetTester tester) async {
    await tester.pumpWidget(App(home: home));
    await tester.pump(const Duration(milliseconds: 400));
    expect(SystemChrome.latestStyle?.statusBarIconBrightness, Brightness.dark);
    expect(SystemChrome.latestStyle?.statusBarBrightness, Brightness.light);
    expect(SystemChrome.latestStyle?.systemNavigationBarColor, Tokens.light.background);
  });

  testWidgets('on a dark theme they are drawn light', (WidgetTester tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await tester.pumpWidget(App(home: home));
    await tester.pump(const Duration(milliseconds: 400));
    expect(SystemChrome.latestStyle?.statusBarIconBrightness, Brightness.light);
    expect(SystemChrome.latestStyle?.systemNavigationBarColor, Tokens.dark.background);
  });

  testWidgets('a preview of one screen leaves the device bars alone', (WidgetTester tester) async {
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(statusBarIconBrightness: Brightness.light));
    await tester.pumpWidget(Preview(tokens: Tokens.light, child: home.preview(const Example('default'))));
    await tester.pump(const Duration(milliseconds: 400));
    expect(SystemChrome.latestStyle?.statusBarIconBrightness, Brightness.light);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
