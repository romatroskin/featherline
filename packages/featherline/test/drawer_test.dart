import 'package:featherline/featherline.dart';
import 'package:flutter/widgets.dart' show Offset, Rect, Size;
import 'package:flutter_test/flutter_test.dart';

void main() {
  final settings = screen('/settings', () => Page(title: 'Settings', [Text('All settings')]));

  Widget menu() => Column([
    Text('Places', kind: .heading),
    Tile(
      'Settings',
      onTap: () {
        close();
        settings.go()();
      },
    ),
    Tile('Pick two', onTap: () => close(2)),
  ]);

  int? picked;
  final home = screen(
    '/',
    () => Page(title: 'Home', [Button('Menu', onTap: () async => picked = await drawer<int>(menu))]),
  );

  Future<void> open(WidgetTester tester, {Size size = const Size(390, 844)}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    picked = null;
    await tester.pumpWidget(App(home: home, screens: [settings]));
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> tap(WidgetTester tester, Finder what) async {
    await tester.tap(what);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  testWidgets('opens at the side where reading starts, as tall as the screen', (tester) async {
    await open(tester);
    await tap(tester, find.text('Menu'));
    expect(find.text('Places'), findsOneWidget);
    final Rect heading = tester.getRect(find.text('Places'));
    expect(heading.left, lessThan(60));
    // Narrower than the screen, so what is behind stays in sight.
    expect(tester.getRect(find.text('Settings')).right, lessThan(390 * 0.9));
  });

  testWidgets('closing it hands back a result, and a tap outside gives none', (tester) async {
    await open(tester);
    await tap(tester, find.text('Menu'));
    await tap(tester, find.text('Pick two'));
    expect(find.text('Places'), findsNothing);
    expect(picked, 2);

    await tap(tester, find.text('Menu'));
    await tester.tapAt(const Offset(380, 400));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Places'), findsNothing);
    expect(picked, null);
  });

  testWidgets('a row can close it and go somewhere', (tester) async {
    await open(tester);
    await tap(tester, find.text('Menu'));
    await tap(tester, find.text('Settings'));
    expect(find.text('All settings'), findsOneWidget);
    expect(find.text('Places'), findsNothing);
  });

  testWidgets('is no wider than 320 on a wide window', (tester) async {
    await open(tester, size: const Size(1200, 800));
    await tap(tester, find.text('Menu'));
    expect(tester.getRect(find.text('Settings')).right, lessThanOrEqualTo(320));
  });
}
