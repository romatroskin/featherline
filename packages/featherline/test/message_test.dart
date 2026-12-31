import 'package:featherline/featherline.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> open(WidgetTester tester, Widget Function() body, {Size size = const Size(400, 700)}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    final home = screen('/', () => Page(title: 'Empty', [body()]));
    await tester.pumpWidget(App(home: home));
    await tester.pump(const Duration(milliseconds: 400));
  }

  group('Message', () {
    testWidgets('sits in the middle of the room left, its words centred', (WidgetTester tester) async {
      int tried = 0;
      await open(
        tester,
        () => Message(
          'No orders yet',
          detail: 'Orders you place show here.',
          action: 'Look again',
          onAction: () => tried++,
        ),
      );
      final Rect words = tester.getRect(find.text('No orders yet'));
      final Rect detail = tester.getRect(find.text('Orders you place show here.'));
      final Rect button = tester.getRect(find.text('Look again'));
      expect(words.center.dx, closeTo(200, 1));
      expect(detail.center.dx, closeTo(200, 1));
      expect(button.center.dx, closeTo(200, 1));
      // One under another: the detail a small gap below, the button further.
      expect(detail.top, closeTo(words.bottom + 8, 0.5));
      expect(button.top, greaterThan(detail.bottom + 16));
      // In the middle of what the page leaves under its header, not at its top.
      expect(words.top, greaterThan(200));
      expect(button.bottom, lessThan(560));
      await tester.tap(find.text('Look again'));
      expect(tried, 1);
    });

    testWidgets('scrolls when it is taller than the room', (WidgetTester tester) async {
      await open(
        tester,
        () => Message(
          'Nothing here',
          detail: List<String>.filled(80, 'More to say.').join(' '),
          action: 'Go',
          onAction: () {},
        ),
        size: const Size(300, 320),
      );
      expect(tester.takeException(), isNull);
      await tester.drag(find.text('Nothing here'), const Offset(0, -2000));
      await tester.pump();
      expect(tester.getRect(find.text('Go')).bottom, lessThanOrEqualTo(320));
    });

    testWidgets('is as tall as its words where the room has no end', (WidgetTester tester) async {
      await open(tester, () => Scroll([const Text('Above'), const Message('Nothing found'), const Text('Below')]));
      expect(tester.takeException(), isNull);
      final double gap = tester.getTopLeft(find.text('Below')).dy - tester.getBottomLeft(find.text('Above')).dy;
      expect(gap, lessThan(160));
    });
  });

  testWidgets('Scroll(center:) puts a few things in the middle', (WidgetTester tester) async {
    await open(tester, () => Scroll(center: true, [const Text('One'), const Text('Two')]));
    final Rect one = tester.getRect(find.text('One'));
    final Rect two = tester.getRect(find.text('Two'));
    expect(two.top, closeTo(one.bottom + 16, 0.5));
    expect((one.top + two.bottom) / 2, greaterThan(300));
  });
}
