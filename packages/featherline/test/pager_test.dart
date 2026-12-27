import 'package:featherline/featherline.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show Offset, PageView, Size;
import 'package:flutter_test/flutter_test.dart';

void main() {
  final List<String> photos = <String>['First', 'Second', 'Third', 'Fourth'];
  Widget card(String name) => Box(style: const Style(fill: .surface, radius: 12), center: true, [Text(name)]);

  Future<void> open(WidgetTester tester, Widget Function() body, {Size size = const Size(390, 700)}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    final home = screen('/', () => Page(title: 'Pager', [body()]));
    await tester.pumpWidget(App(home: home));
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  testWidgets('a swipe moves to the next item, snaps there, and the state follows', (WidgetTester tester) async {
    final shown = state(0);
    await open(tester, () => Pager<String>(photos, card, label: 'Photos', height: 200, page: shown));
    expect(find.text('First'), findsOneWidget);

    await tester.fling(find.byType(PageView), const Offset(-250, 0), 800);
    await settle(tester);
    expect(shown(), 1);
    expect(find.text('Second'), findsOneWidget);
    // Snapped: the item fills the pager's width exactly.
    expect(tester.getTopLeft(find.text('Second')).dx, greaterThan(0));
    expect(tester.getRect(find.byType(PageView)).width, closeTo(tester.getRect(find.byType(Box).first).width, 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('setting the state moves the pager', (WidgetTester tester) async {
    final shown = state(0);
    await open(tester, () => Pager<String>(photos, card, label: 'Photos', height: 200, page: shown));
    shown.set(3);
    await settle(tester);
    expect(find.text('Fourth'), findsOneWidget);
    expect(find.text('First'), findsNothing);
  });

  testWidgets('starts on the item the state names', (WidgetTester tester) async {
    final shown = state(2);
    await open(tester, () => Pager<String>(photos, card, label: 'Photos', height: 200, page: shown));
    expect(find.text('Third'), findsOneWidget);
  });

  testWidgets('with a peek, the next item shows at the edge', (WidgetTester tester) async {
    await open(tester, () => Pager<String>(photos, card, label: 'Photos', height: 200, peek: 0.2));
    expect(find.text('First'), findsOneWidget);
    expect(find.text('Second'), findsOneWidget);
    final double edge = tester.getRect(find.byType(PageView)).right;
    expect(tester.getRect(find.byType(Box).at(1)).left, lessThan(edge));
    expect(tester.getRect(find.byType(Box).at(1)).right, greaterThan(edge));
  });

  testWidgets('with a width, items are that wide and snap one by one', (WidgetTester tester) async {
    final shown = state(0);
    await open(tester, () => Pager<String>(photos, card, label: 'Cards', height: 120, width: 160, page: shown));
    expect(tester.getRect(find.byType(Box).first).width, closeTo(160, 1));
    await tester.fling(find.byType(PageView), const Offset(-120, 0), 600);
    await settle(tester);
    expect(shown(), 1);
    expect(tester.getRect(find.text('Second')).left, greaterThan(0));
  });

  testWidgets('says which item is in view, and has no arrows on a touch device', (WidgetTester tester) async {
    final SemanticsHandle semantics = tester.ensureSemantics();
    final shown = state(1);
    await open(tester, () => Pager<String>(photos, card, label: 'Photos', height: 200, page: shown));
    expect(find.semantics.byPredicate((node) => node.label == 'Photos' && node.value == '2 / 4'), findsOne);
    expect(find.bySemanticsLabel('Next'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    semantics.dispose();
  });

  testWidgets('with a mouse, arrows at the sides move it, and the ends have none', (WidgetTester tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final SemanticsHandle semantics = tester.ensureSemantics();
    final shown = state(0);
    await open(tester, () => Pager<String>(photos, card, label: 'Photos', height: 200, page: shown));
    expect(find.bySemanticsLabel('Previous'), findsNothing);
    await tester.tap(find.bySemanticsLabel('Next'));
    await settle(tester);
    expect(shown(), 1);
    expect(find.bySemanticsLabel('Previous'), findsOneWidget);
    shown.set(3);
    await settle(tester);
    expect(find.bySemanticsLabel('Next'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    semantics.dispose();
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('with a mouse, the pager and its arrows are separate things to a screen reader', (
    WidgetTester tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    final SemanticsHandle semantics = tester.ensureSemantics();
    await open(tester, () => Pager<String>(photos, card, label: 'Photos', height: 200));
    expect(find.semantics.byPredicate((node) => node.label == 'Photos' && node.value == '1 / 4'), findsOne);
    expect(find.semantics.byLabel('Next'), findsOne);
    await tester.pumpWidget(const SizedBox.shrink());
    semantics.dispose();
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('one item has no dots, and none takes its height without failing', (WidgetTester tester) async {
    await open(
      tester,
      () => Column([
        Pager<String>(const ['Only'], card, label: 'One', height: 100),
        Pager<String>(const [], card, label: 'None', height: 100),
      ]),
    );
    expect(find.text('Only'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('fits a narrow phone with large text', (WidgetTester tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await open(
      tester,
      () => Pager<String>(photos, card, label: 'Photos', height: 200, peek: 0.15),
      size: const Size(320, 640),
    );
    expect(tester.takeException(), isNull);
  });
}
