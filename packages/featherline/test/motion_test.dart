import 'package:featherline/featherline.dart';
import 'package:flutter/semantics.dart' show SemanticsNode;
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter/widgets.dart' as fl;
import 'package:flutter_test/flutter_test.dart';

/// Shows [child] on a screen of 800 by 600, with motion reduced or not.
Future<void> show(WidgetTester tester, Widget child, {bool reduced = false}) async {
  await tester.pumpWidget(
    Preview(
      tokens: Tokens.light,
      child: fl.Builder(
        builder: (fl.BuildContext context) => fl.MediaQuery(
          data: fl.MediaQuery.of(context).copyWith(disableAnimations: reduced),
          child: fl.Padding(
            padding: const fl.EdgeInsets.all(20),
            child: fl.Align(
              alignment: fl.Alignment.topLeft,
              child: fl.SizedBox(width: 400, child: child),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

const Duration half = Duration(milliseconds: 100);
const Duration whole = Duration(milliseconds: 300);

void main() {
  group('Animated', () {
    late Cell<double> target;
    late List<double> seen;

    Widget number() => Watch(
      () => Animated(
        value: target(),
        builder: (double value) {
          seen.add(value);
          return Text('$value');
        },
      ),
    );

    setUp(() {
      target = state(0.0);
      seen = <double>[];
    });

    testWidgets('starts at its value and eases to a new one', (WidgetTester tester) async {
      await show(tester, number());
      expect(seen.last, 0);

      target.set(1);
      await tester.pump();
      await tester.pump(half);
      expect(seen.last, greaterThan(0));
      expect(seen.last, lessThan(1));

      await tester.pump(whole);
      expect(seen.last, 1);
    });

    testWidgets('a change halfway sets off from where the number is', (WidgetTester tester) async {
      await show(tester, number());
      target.set(1);
      await tester.pump();
      await tester.pump(half);
      final double reached = seen.last;

      target.set(0);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 10));
      expect(seen.last, lessThanOrEqualTo(reached));
      expect(seen.last, greaterThan(0), reason: 'it did not jump to the end');

      await tester.pump(whole);
      expect(seen.last, 0);
    });

    testWidgets('with reduced motion the number is simply the new value', (WidgetTester tester) async {
      await show(tester, number(), reduced: true);
      target.set(1);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1));
      expect(seen.last, 1);
    });

    testWidgets('a loop goes round, and stands still with reduced motion', (WidgetTester tester) async {
      Widget loop() => Animated.loop(
        period: const Duration(seconds: 1),
        builder: (double value) {
          seen.add(value);
          return const Text('round');
        },
      );

      await show(tester, loop());
      await tester.pump(const Duration(milliseconds: 250));
      expect(seen.last, closeTo(0.25, 0.05));
      await tester.pump(const Duration(milliseconds: 1000));
      expect(seen.last, closeTo(0.25, 0.05), reason: 'a second later it is in the same place');

      await tester.pumpWidget(const fl.SizedBox.shrink());
      seen.clear();
      await show(tester, loop(), reduced: true);
      await tester.pump(const Duration(milliseconds: 400));
      expect(seen.toSet(), <double>{0});
    });
  });

  group('Unfold', () {
    testWidgets('closed, its content is not on screen and takes no room', (WidgetTester tester) async {
      await show(tester, const Unfold(open: false, [Text('Rest it a week')]));
      expect(find.text('Rest it a week'), findsNothing);
      expect(tester.getSize(find.byType(Unfold)).height, 0);
    });

    testWidgets('grows to its content\'s height when opened, and back', (WidgetTester tester) async {
      final Cell<bool> open = state(false);
      await show(tester, Watch(() => Unfold(open: open(), const [Text('Rest it a week'), Text('Then open it')])));

      open.set(true);
      await tester.pump();
      await tester.pump(half);
      final double part = tester.getSize(find.byType(Unfold)).height;
      await tester.pump(whole);
      final double full = tester.getSize(find.byType(Unfold)).height;
      expect(part, greaterThan(0));
      expect(part, lessThan(full));
      expect(find.text('Then open it'), findsOneWidget);

      open.set(false);
      await tester.pump();
      await tester.pump(whole);
      expect(find.text('Then open it'), findsNothing);
      expect(tester.getSize(find.byType(Unfold)).height, 0);
    });
  });

  group('Accordion', () {
    testWidgets('opens and closes on a tap of its heading', (WidgetTester tester) async {
      await show(tester, const Accordion('Shipping', [Text('Sent on Thursdays')]));
      expect(find.text('Sent on Thursdays'), findsNothing);

      await tester.tap(find.text('Shipping'));
      await tester.pump();
      await tester.pump(whole);
      expect(find.text('Sent on Thursdays'), findsOneWidget);

      await tester.tap(find.text('Shipping'));
      await tester.pump();
      await tester.pump(whole);
      expect(find.text('Sent on Thursdays'), findsNothing);
    });

    testWidgets('can start open', (WidgetTester tester) async {
      await show(tester, const Accordion('Shipping', startOpen: true, [Text('Sent on Thursdays')]));
      expect(find.text('Sent on Thursdays'), findsOneWidget);
    });

    testWidgets('follows a state held outside, so one of several can be open', (WidgetTester tester) async {
      final Cell<bool> shipping = state(true);
      final Cell<bool> returns = state(false);
      await show(
        tester,
        Column([
          Accordion('Shipping', open: shipping, const [Text('Sent on Thursdays')]),
          Accordion('Returns', open: returns, const [Text('Within 30 days')]),
        ]),
      );
      expect(find.text('Sent on Thursdays'), findsOneWidget);
      expect(find.text('Within 30 days'), findsNothing);

      shipping.set(false);
      returns.set(true);
      await tester.pump();
      await tester.pump(whole);
      expect(find.text('Sent on Thursdays'), findsNothing);
      expect(find.text('Within 30 days'), findsOneWidget);

      await tester.tap(find.text('Returns'));
      await tester.pump();
      expect(returns.peek(), false);
    });

    testWidgets('its heading is a full touch target and opens from the keyboard', (WidgetTester tester) async {
      await show(tester, const Accordion('Shipping', subtitle: 'By post', [Text('Sent on Thursdays')]));
      expect(tester.getSize(find.byType(Pressable)).height, greaterThanOrEqualTo(48));

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      await tester.pump(whole);
      expect(find.text('Sent on Thursdays'), findsOneWidget);
    });

    testWidgets('tells screen readers it is a button and whether it is expanded', (WidgetTester tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await show(tester, const Accordion('Shipping', subtitle: 'By post', [Text('Sent on Thursdays')]));
      final Finder heading = find.bySemanticsLabel('Shipping, By post');
      expect(tester.getSemantics(heading), isSemantics(isButton: true, hasTapAction: true, isExpanded: false));

      await tester.tap(find.text('Shipping'));
      await tester.pump();
      await tester.pump(whole);
      expect(tester.getSemantics(heading), isSemantics(isButton: true, hasTapAction: true, isExpanded: true));
      handle.dispose();
    });
  });

  group('Progress', () {
    testWidgets('says its label and how far along it is', (WidgetTester tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await show(tester, const Progress(0.4, label: 'Roasting'));
      final SemanticsNode node = tester.getSemantics(find.bySemanticsLabel('Roasting'));
      expect(node.value, '40%');
      expect(tester.getSize(find.byType(Progress)), const fl.Size(400, 6));
      handle.dispose();
    });

    testWidgets('keeps an amount outside 0 to 1 inside it', (WidgetTester tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await show(tester, const Progress(1.7, label: 'Roasting'));
      expect(tester.getSemantics(find.bySemanticsLabel('Roasting')).value, '100%');
      expect(tester.takeException(), isNull);
      handle.dispose();
    });

    testWidgets('with no amount it travels and says no percentage', (WidgetTester tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await show(tester, const Progress(null, label: 'Uploading'));
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.getSemantics(find.bySemanticsLabel('Uploading')).value, '');
      expect(tester.takeException(), isNull);
      handle.dispose();
    });
  });

  group('Skeleton', () {
    testWidgets('is the size asked for, or as wide as it can be', (WidgetTester tester) async {
      await show(tester, const Column([Skeleton(width: 48, height: 48, radius: 24), Skeleton(height: 120)]));
      final Finder blocks = find.descendant(of: find.byType(Skeleton), matching: find.byType(fl.DecoratedBox));
      expect(tester.getSize(blocks.first), const fl.Size(48, 48));
      expect(tester.getSize(blocks.last), const fl.Size(400, 120));
    });

    testWidgets('stands in for lines of text, the last one shorter', (WidgetTester tester) async {
      await show(tester, const Skeleton.text(lines: 3));
      final Finder blocks = find.descendant(of: find.byType(Skeleton), matching: find.byType(fl.DecoratedBox));
      expect(blocks, findsNWidgets(3));
      expect(tester.getSize(blocks.first).width, 400);
      expect(tester.getSize(blocks.last).width, 240);
    });

    testWidgets('is skipped by screen readers', (WidgetTester tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await show(tester, const Skeleton.text(lines: 2));
      expect(find.semantics.byPredicate((SemanticsNode node) => node.label.isNotEmpty), findsNothing);
      handle.dispose();
    });
  });
}
