import 'package:featherline/featherline.dart';
import 'package:flutter/semantics.dart' show CustomSemanticsAction, SemanticsNode;
import 'package:flutter/widgets.dart' as fl;
import 'package:flutter_test/flutter_test.dart';

/// Shows [child] in a column 400 wide, as a page would.
Future<void> show(
  WidgetTester tester,
  Widget child, {
  bool reduced = false,
  fl.TextDirection direction = fl.TextDirection.ltr,
}) async {
  await tester.pumpWidget(
    Preview(
      tokens: Tokens.light,
      child: fl.Builder(
        builder: (fl.BuildContext context) => fl.MediaQuery(
          data: fl.MediaQuery.of(context).copyWith(disableAnimations: reduced),
          child: fl.Directionality(
            textDirection: direction,
            child: fl.Align(
              alignment: fl.Alignment.topLeft,
              child: fl.SizedBox(width: 400, child: Column([child])),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  group('Pull', () {
    late List<double> seen;
    late Cell<double> at;

    Widget handle({bool enabled = true}) => Pull(
      axis: fl.Axis.horizontal,
      stops: const [-160, 0, 80],
      at: at,
      enabled: enabled,
      builder: (double pulled) {
        seen.add(pulled);
        return const fl.SizedBox(height: 60, child: Box([Text('Card')]));
      },
    );

    setUp(() {
      seen = <double>[];
      at = state(0.0);
    });

    testWidgets('follows the finger, and not past its furthest stops', (WidgetTester tester) async {
      await show(tester, handle());
      final TestGesture finger = await tester.startGesture(tester.getCenter(find.text('Card')));
      await finger.moveBy(const fl.Offset(-30, 0));
      await finger.moveBy(const fl.Offset(-40, 0));
      await tester.pump();
      expect(seen.last, lessThan(0));
      expect(seen.last, greaterThanOrEqualTo(-70));

      await finger.moveBy(const fl.Offset(-500, 0));
      await tester.pump();
      expect(seen.last, -160);

      await finger.moveBy(const fl.Offset(900, 0));
      await tester.pump();
      expect(seen.last, 80);
      await finger.up();
      await settle(tester);
    });

    testWidgets('let go, it settles on the nearest stop and says so', (WidgetTester tester) async {
      await show(tester, handle());
      await tester.drag(find.text('Card'), const fl.Offset(-120, 0));
      await settle(tester);
      expect(seen.last, -160);
      expect(at.peek(), -160);

      await tester.drag(find.text('Card'), const fl.Offset(50, 0));
      await settle(tester);
      expect(seen.last, -160, reason: 'not far enough to leave');

      await tester.drag(find.text('Card'), const fl.Offset(110, 0));
      await settle(tester);
      expect(seen.last, 0);
      expect(at.peek(), 0);
    });

    testWidgets('a flick carries on to the next stop that way', (WidgetTester tester) async {
      await show(tester, handle());
      // Too short a move to reach the stop by distance: it stops 42 along,
      // nearer to 0 than to -160. Only its speed takes it on.
      await tester.fling(find.text('Card'), const fl.Offset(-60, 0), 1500);
      await settle(tester);
      expect(seen.last, -160);

      await tester.fling(find.text('Card'), const fl.Offset(60, 0), 1500);
      await settle(tester);
      expect(seen.last, 0, reason: 'one stop at a time');
    });

    testWidgets('goes where its state is set from outside', (WidgetTester tester) async {
      await show(tester, handle());
      at.set(-160);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(seen.last, lessThan(0));
      expect(seen.last, greaterThan(-160), reason: 'on its way');
      await settle(tester);
      expect(seen.last, -160);

      at.set(0);
      await settle(tester);
      expect(seen.last, 0);
    });

    testWidgets('with reduced motion it is simply at the stop', (WidgetTester tester) async {
      await show(tester, handle(), reduced: true);
      at.set(-160);
      await tester.pump();
      expect(seen.last, -160);
    });

    testWidgets('switched off, it does not move', (WidgetTester tester) async {
      await show(tester, handle(enabled: false));
      await tester.drag(find.text('Card'), const fl.Offset(-120, 0), warnIfMissed: false);
      await settle(tester);
      expect(seen.toSet(), <double>{0});
    });
  });

  group('Swipe', () {
    late List<String> done;

    Widget row(String title) => Swipe(
      start: [SwipeAction('Pin', tone: .neutral, onTap: () => done.add('Pin $title'))],
      end: [
        SwipeAction('Archive', onTap: () => done.add('Archive $title')),
        SwipeAction('Delete', tone: .danger, onTap: () => done.add('Delete $title')),
      ],
      child: Tile(title, subtitle: 'Two bags', onTap: () => done.add('Open $title')),
    );

    setUp(() => done = <String>[]);

    testWidgets('closed, it shows only its row, and the row works as usual', (WidgetTester tester) async {
      await show(tester, row('Order 1042'));
      expect(find.text('Delete'), findsNothing);
      await tester.tap(find.text('Order 1042'));
      expect(done, <String>['Open Order 1042']);
    });

    testWidgets('pulled toward the start, it stays open on the actions behind its end', (WidgetTester tester) async {
      await show(tester, row('Order 1042'));
      await tester.drag(find.text('Order 1042'), const fl.Offset(-140, 0));
      await settle(tester);
      expect(find.text('Archive'), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);
      expect(find.text('Pin'), findsNothing);
      // The actions are at the end of the row, each a full touch target.
      expect(tester.getRect(find.text('Delete')).center.dx, greaterThan(300));
      final fl.Size action = tester.getSize(find.ancestor(of: find.text('Delete'), matching: find.byType(Pressable)));
      expect(action.width, 88);
      expect(action.height, greaterThanOrEqualTo(48));
    });

    testWidgets('pulled the other way, it shows the actions behind its start', (WidgetTester tester) async {
      await show(tester, row('Order 1042'));
      await tester.drag(find.text('Order 1042'), const fl.Offset(80, 0));
      await settle(tester);
      expect(find.text('Pin'), findsOneWidget);
      expect(find.text('Delete'), findsNothing);
      expect(tester.getRect(find.text('Pin')).center.dx, lessThan(100));
    });

    testWidgets('choosing an action does it and closes the row', (WidgetTester tester) async {
      await show(tester, row('Order 1042'));
      await tester.drag(find.text('Order 1042'), const fl.Offset(-140, 0));
      await settle(tester);
      await tester.tap(find.text('Delete'));
      await settle(tester);
      expect(done, <String>['Delete Order 1042']);
      expect(find.text('Delete'), findsNothing);
    });

    testWidgets('a tap on an open row closes it and does nothing else', (WidgetTester tester) async {
      await show(tester, row('Order 1042'));
      await tester.drag(find.text('Order 1042'), const fl.Offset(-140, 0));
      await settle(tester);
      // The row has moved aside by its two actions; this is on what is
      // left of it.
      final double middle = tester.getCenter(find.byType(Swipe)).dy;
      await tester.tapAt(fl.Offset(100, middle));
      await settle(tester);
      expect(done, isEmpty);
      expect(find.text('Delete'), findsNothing);
    });

    testWidgets('opening one row closes the other', (WidgetTester tester) async {
      await show(tester, Column([row('Order 1042'), row('Order 1043')]));
      await tester.drag(find.text('Order 1042'), const fl.Offset(-140, 0));
      await settle(tester);
      expect(find.text('Delete'), findsOneWidget);

      await tester.drag(find.text('Order 1043'), const fl.Offset(-140, 0));
      await settle(tester);
      expect(find.text('Delete'), findsOneWidget);
      await tester.tap(find.text('Delete'));
      await settle(tester);
      expect(done, <String>['Delete Order 1043']);
    });

    testWidgets('where text runs right to left, the sides are the other way round', (WidgetTester tester) async {
      await show(tester, row('Order 1042'), direction: fl.TextDirection.rtl);
      await tester.drag(find.text('Order 1042'), const fl.Offset(140, 0));
      await settle(tester);
      expect(find.text('Delete'), findsOneWidget);
      expect(tester.getRect(find.text('Delete')).center.dx, lessThan(200));
    });

    testWidgets('a screen reader can do the actions by name, without pulling', (WidgetTester tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await show(tester, row('Order 1042'));
      final Finder holder = find.byWidgetPredicate(
        (fl.Widget widget) => widget is fl.Semantics && widget.properties.customSemanticsActions != null,
      );
      final SemanticsNode node = tester.getSemantics(holder);
      final Set<String> offered = <String>{
        for (final int id in node.getSemanticsData().customSemanticsActionIds ?? const <int>[])
          CustomSemanticsAction.getAction(id)!.label!,
      };
      expect(offered, <String>{'Pin', 'Archive', 'Delete'});

      tester.widget<fl.Semantics>(holder).properties.customSemanticsActions![const CustomSemanticsAction(
        label: 'Delete',
      )]!();
      await settle(tester);
      expect(done, <String>['Delete Order 1042']);
      handle.dispose();
    });

    testWidgets('its actions can be read in every tone, light and dark', (WidgetTester tester) async {
      for (final Tokens tokens in <Tokens>[Tokens.light, Tokens.dark]) {
        for (final fl.Offset pull in const <fl.Offset>[fl.Offset(-140, 0), fl.Offset(80, 0)]) {
          await tester.pumpWidget(
            Preview(
              tokens: tokens,
              child: fl.Align(
                alignment: fl.Alignment.topLeft,
                child: fl.SizedBox(width: 400, child: Column([row('Order 1042')])),
              ),
            ),
          );
          await tester.pump();
          await tester.drag(find.text('Order 1042'), pull);
          await settle(tester);
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          await tester.pumpWidget(const fl.SizedBox.shrink());
        }
      }
    });
  });
}
