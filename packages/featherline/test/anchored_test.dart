import 'package:featherline/featherline.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/semantics.dart' show SemanticsNode;
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter/widgets.dart' as fl;
import 'package:flutter_test/flutter_test.dart';

const Style card = Style(fill: .surface, border: .border, radius: 12);

/// Shows [child] at [at] on a screen of 800 by 600.
Future<void> show(WidgetTester tester, Widget child, {fl.Alignment at = fl.Alignment.topLeft}) async {
  await tester.pumpWidget(
    Preview(
      tokens: Tokens.light,
      child: fl.Padding(
        padding: const fl.EdgeInsets.all(20),
        child: fl.Align(alignment: at, child: child),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 300));
}

Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  group('Anchored', () {
    late Cell<bool> open;
    late int closes;

    Widget note({AnchorSide side = AnchorSide.below, AnchorAlign align = AnchorAlign.start, bool matchWidth = false}) =>
        Watch(
          () => Anchored(
            open: open(),
            onClose: () {
              closes++;
              open.set(false);
            },
            side: side,
            align: align,
            matchWidth: matchWidth,
            panel: () => const Box([Text('Rest it a week')], style: card),
            child: Button('Why wait?', onTap: () => open.set(true)),
          ),
        );

    setUp(() {
      open = state(false);
      closes = 0;
    });

    testWidgets('shows its panel only while open, under the anchor, edges together', (WidgetTester tester) async {
      await show(tester, note());
      expect(find.text('Rest it a week'), findsNothing);

      await tester.tap(find.text('Why wait?'));
      await settle(tester);
      expect(find.text('Rest it a week'), findsOneWidget);

      final fl.Rect anchor = tester.getRect(find.byType(Button));
      final fl.Rect panel = tester.getRect(find.byType(Box).last);
      expect(panel.top, greaterThanOrEqualTo(anchor.bottom));
      expect(panel.top - anchor.bottom, lessThan(12));
      expect(panel.left, anchor.left);

      open.set(false);
      await settle(tester);
      expect(find.text('Rest it a week'), findsNothing);
    });

    testWidgets('opens above when there is no room below', (WidgetTester tester) async {
      open.set(true);
      await show(tester, note(), at: fl.Alignment.bottomLeft);
      final fl.Rect anchor = tester.getRect(find.byType(Button));
      final fl.Rect panel = tester.getRect(find.byType(Box).last);
      expect(panel.bottom, lessThanOrEqualTo(anchor.top));
    });

    testWidgets('stays inside the screen at its edge', (WidgetTester tester) async {
      open.set(true);
      await show(tester, note(align: AnchorAlign.center), at: fl.Alignment.topRight);
      final fl.Rect panel = tester.getRect(find.byType(Box).last);
      expect(panel.right, lessThanOrEqualTo(800 - 8));
      expect(panel.left, greaterThanOrEqualTo(8));
    });

    testWidgets('opens beside the anchor when asked', (WidgetTester tester) async {
      open.set(true);
      await show(tester, note(side: AnchorSide.end));
      final fl.Rect anchor = tester.getRect(find.byType(Button));
      final fl.Rect panel = tester.getRect(find.byType(Box).last);
      expect(panel.left, greaterThanOrEqualTo(anchor.right));
      expect(panel.top, anchor.top);
    });

    testWidgets('can be as wide as its anchor', (WidgetTester tester) async {
      open.set(true);
      await show(tester, fl.SizedBox(width: 400, child: note(matchWidth: true)));
      expect(tester.getSize(find.byType(Box).last).width, greaterThanOrEqualTo(400));
    });

    testWidgets('a tap outside closes; a tap on the panel or the anchor does not', (WidgetTester tester) async {
      open.set(true);
      await show(tester, note());

      await tester.tap(find.text('Rest it a week'));
      await settle(tester);
      expect(closes, 0);

      await tester.tap(find.text('Why wait?'));
      await settle(tester);
      expect(closes, 0);

      await tester.tapAt(const fl.Offset(700, 500));
      await settle(tester);
      expect(closes, 1);
      expect(find.text('Rest it a week'), findsNothing);
    });

    testWidgets('Escape closes it', (WidgetTester tester) async {
      await show(tester, note());
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await settle(tester);
      expect(find.text('Rest it a week'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settle(tester);
      expect(closes, 1);
      expect(find.text('Rest it a week'), findsNothing);
    });
  });

  group('Tooltip', () {
    testWidgets('appears under the pointer after a moment and leaves with it', (WidgetTester tester) async {
      await show(tester, Tooltip('Share the roast log', child: Button('Share', onTap: () {})));
      expect(find.text('Share the roast log'), findsNothing);

      final TestGesture mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: fl.Offset.zero);
      await mouse.moveTo(tester.getCenter(find.text('Share')));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Share the roast log'), findsNothing, reason: 'not at once');

      await tester.pump(Tooltip.wait);
      await settle(tester);
      expect(find.text('Share the roast log'), findsOneWidget);

      await mouse.moveTo(const fl.Offset(700, 500));
      await settle(tester);
      expect(find.text('Share the roast log'), findsNothing);
      await mouse.removePointer();
    });

    testWidgets('appears on a long press and goes by itself', (WidgetTester tester) async {
      var taps = 0;
      await show(tester, Tooltip('Share the roast log', child: Button('Share', onTap: () => taps++)));
      await tester.longPress(find.text('Share'));
      await settle(tester);
      expect(find.text('Share the roast log'), findsOneWidget);
      expect(taps, 0, reason: 'holding is not tapping');

      await tester.pump(Tooltip.stay);
      await settle(tester);
      expect(find.text('Share the roast log'), findsNothing);
    });

    testWidgets('a tap still reaches the control', (WidgetTester tester) async {
      var taps = 0;
      await show(tester, Tooltip('Share the roast log', child: Button('Share', onTap: () => taps++)));
      await tester.tap(find.text('Share'));
      await settle(tester);
      expect(taps, 1);
    });

    testWidgets('appears when the control is focused from the keyboard', (WidgetTester tester) async {
      await show(tester, Tooltip('Share the roast log', child: Button('Share', onTap: () {})));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await settle(tester);
      expect(find.text('Share the roast log'), findsOneWidget);
    });

    testWidgets('gives its words to screen readers', (WidgetTester tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await show(tester, Tooltip('Share the roast log', child: Button('Share', onTap: () {})));
      expect(find.semantics.byPredicate((SemanticsNode node) => node.tooltip == 'Share the roast log'), findsOne);
      handle.dispose();
    });
  });

  group('Menu', () {
    late List<String> chosen;

    Widget menu() => Menu(
      'More',
      items: [
        MenuItem('Rename', onTap: () => chosen.add('Rename')),
        MenuItem('Duplicate', onTap: () => chosen.add('Duplicate')),
        MenuItem('Delete', danger: true, onTap: () => chosen.add('Delete')),
        const MenuItem('Archive', onTap: null),
      ],
    );

    setUp(() => chosen = <String>[]);

    testWidgets('opens its list under the button and closes when an item is chosen', (WidgetTester tester) async {
      await show(tester, menu());
      expect(find.text('Rename'), findsNothing);

      await tester.tap(find.text('More'));
      await settle(tester);
      expect(find.text('Rename'), findsOneWidget);
      expect(find.text('Archive'), findsOneWidget);
      expect(tester.getTopLeft(find.text('Rename')).dy, greaterThan(tester.getRect(find.byType(Button)).bottom));

      await tester.tap(find.text('Duplicate'));
      await settle(tester);
      expect(chosen, <String>['Duplicate']);
      expect(find.text('Rename'), findsNothing);
    });

    testWidgets('every row is a full touch target, and one width', (WidgetTester tester) async {
      await show(tester, menu());
      await tester.tap(find.text('More'));
      await settle(tester);
      final Iterable<fl.Size> rows = <String>['Rename', 'Duplicate', 'Delete', 'Archive'].map(
        (String label) => tester.getSize(find.ancestor(of: find.text(label), matching: find.byType(Pressable)).first),
      );
      expect(rows.every((fl.Size size) => size.height >= 48), true);
      expect(rows.map((fl.Size size) => size.width).toSet().length, 1);
      expect(rows.first.width, greaterThanOrEqualTo(150));
    });

    testWidgets('an item that is switched off does nothing and leaves the list open', (WidgetTester tester) async {
      await show(tester, menu());
      await tester.tap(find.text('More'));
      await settle(tester);
      await tester.tap(find.text('Archive'));
      await settle(tester);
      expect(chosen, isEmpty);
      expect(find.text('Rename'), findsOneWidget);
    });

    testWidgets('closes on a tap outside, on Escape, and on its own button', (WidgetTester tester) async {
      await show(tester, menu());

      await tester.tap(find.text('More'));
      await settle(tester);
      await tester.tapAt(const fl.Offset(700, 500));
      await settle(tester);
      expect(find.text('Rename'), findsNothing);

      await tester.tap(find.text('More'));
      await settle(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settle(tester);
      expect(find.text('Rename'), findsNothing);

      await tester.tap(find.text('More'));
      await settle(tester);
      await tester.tap(find.text('More'));
      await settle(tester);
      expect(find.text('Rename'), findsNothing);
      expect(chosen, isEmpty);
    });

    testWidgets('works from the keyboard: Enter opens, arrows move, Enter chooses', (WidgetTester tester) async {
      await show(tester, menu());
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await settle(tester);
      expect(find.text('Rename'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await settle(tester);
      expect(chosen, <String>['Duplicate']);
      expect(find.text('Rename'), findsNothing);
    });

    testWidgets('opened by a tap, no item is given the keyboard; from the keyboard, the first is', (
      WidgetTester tester,
    ) async {
      await show(tester, menu());
      await tester.tap(find.text('More'));
      await settle(tester);
      expect(fl.FocusManager.instance.primaryFocus, isA<fl.FocusScopeNode>(), reason: 'the list, not an item');
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settle(tester);
      expect(find.text('Rename'), findsNothing);

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await settle(tester);
      expect(find.text('Rename'), findsOneWidget);
      expect(fl.FocusManager.instance.primaryFocus, isNot(isA<fl.FocusScopeNode>()), reason: 'the first item');
    });

    testWidgets('an opener of your own opens it and is told when it is open', (WidgetTester tester) async {
      await show(
        tester,
        Menu(
          'Sort',
          items: [MenuItem('Newest first', onTap: () => chosen.add('Newest first'))],
          opener: (VoidCallback toggle, bool open) => Button(open ? 'Sort (open)' : 'Sort', onTap: toggle),
        ),
      );
      await tester.tap(find.text('Sort'));
      await settle(tester);
      expect(find.text('Sort (open)'), findsOneWidget);
      await tester.tap(find.text('Newest first'));
      await settle(tester);
      expect(chosen, <String>['Newest first']);
      expect(find.text('Sort'), findsOneWidget);
    });

    testWidgets('a long list near the bottom of the screen stays on it', (WidgetTester tester) async {
      await show(
        tester,
        Menu('Roasts', items: [for (var i = 1; i <= 30; i++) MenuItem('Batch $i', onTap: () {})]),
        at: fl.Alignment.bottomLeft,
      );
      await tester.tap(find.text('Roasts'));
      await settle(tester);
      expect(tester.takeException(), isNull);
      final fl.Rect list = tester.getRect(find.byType(fl.SingleChildScrollView).last);
      expect(list.top, greaterThanOrEqualTo(8));
      expect(list.bottom, lessThanOrEqualTo(600 - 8));
    });
  });
}
