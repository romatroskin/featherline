import 'package:featherline/featherline.dart';
import 'package:flutter/widgets.dart' show Rect, Size;
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pumpAt(WidgetTester tester, Size size, Screen0 home) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(App(home: home));
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('page content is kept to the content width and centred on a wide screen', (
    WidgetTester tester,
  ) async {
    final name = state('');
    final home = screen(
      '/',
      () => Page(title: 'Form', [Input(name, label: 'Name'), Button('Save', onTap: () {})]),
    );

    await pumpAt(tester, const Size(1200, 800), home);
    final Rect button = tester.getRect(find.text('Save'));
    final double width = tester.getSize(find.byType(Button)).width;
    expect(width, lessThanOrEqualTo(Tokens.light.contentWidth));
    expect(width, greaterThan(500));
    expect(button.center.dx, closeTo(600, 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('on a phone the content uses the full width', (WidgetTester tester) async {
    final home = screen('/', () => Page(title: 'Form', [Button('Save', onTap: () {})]));
    await pumpAt(tester, const Size(390, 844), home);
    expect(tester.getSize(find.byType(Button)).width, closeTo(390 - 32, 1));
  });

  testWidgets('fullWidth lets a page use the whole screen', (WidgetTester tester) async {
    final home = screen(
      '/',
      () => Page(title: 'Wide', fullWidth: true, [Button('Save', onTap: () {})]),
    );
    await pumpAt(tester, const Size(1200, 800), home);
    expect(tester.getSize(find.byType(Button)).width, closeTo(1200 - 32, 1));
  });
}
