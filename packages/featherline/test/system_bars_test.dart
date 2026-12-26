import 'package:featherline/featherline.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show AnnotatedRegion;
import 'package:flutter_test/flutter_test.dart';

void main() {
  final home = screen('/', () => Page(title: 'Home', [const Text('Hello')]));
  final bars = find.byType(AnnotatedRegion<SystemUiOverlayStyle>);

  /// What the app asks of the device's bars.
  SystemUiOverlayStyle asked(WidgetTester tester) =>
      tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(bars).value;

  testWidgets('on a light theme the clock and battery are drawn dark', (WidgetTester tester) async {
    await tester.pumpWidget(App(home: home));
    await tester.pump(const Duration(milliseconds: 400));
    expect(asked(tester).statusBarIconBrightness, Brightness.dark);
    expect(asked(tester).statusBarBrightness, Brightness.light);
    expect(asked(tester).systemNavigationBarColor, Tokens.light.background);
    expect(asked(tester).systemNavigationBarIconBrightness, Brightness.dark);
  });

  testWidgets('on a dark theme they are drawn light', (WidgetTester tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await tester.pumpWidget(App(home: home));
    await tester.pump(const Duration(milliseconds: 400));
    expect(asked(tester).statusBarIconBrightness, Brightness.light);
    expect(asked(tester).statusBarBrightness, Brightness.dark);
    expect(asked(tester).systemNavigationBarColor, Tokens.dark.background);
  });

  testWidgets('a preview of one screen leaves the device bars alone', (WidgetTester tester) async {
    await tester.pumpWidget(Preview(tokens: Tokens.light, child: home.preview(const Example('default'))));
    await tester.pump(const Duration(milliseconds: 400));
    expect(bars, findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
