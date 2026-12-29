import 'package:featherline/featherline.dart';
import 'package:flutter/widgets.dart' as fl;
import 'package:flutter_test/flutter_test.dart';

/// Shows [child] in a column 400 wide, as a page would.
Future<void> show(WidgetTester tester, Widget child, {Tokens tokens = Tokens.light}) async {
  await tester.pumpWidget(
    Preview(
      tokens: tokens,
      child: fl.Padding(
        padding: const fl.EdgeInsets.all(20),
        child: fl.Align(
          alignment: fl.Alignment.topLeft,
          child: fl.SizedBox(width: 400, child: Column([child])),
        ),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  group('Badge', () {
    testWidgets('is as wide as its words, also in a column that stretches', (WidgetTester tester) async {
      await show(tester, const Badge('New'));
      expect(find.text('New'), findsOneWidget);
      final fl.Size size = tester.getSize(find.byType(fl.DecoratedBox).last);
      expect(size.width, lessThan(80));
      expect(size.height, greaterThanOrEqualTo(20));
    });

    testWidgets('a count shows nothing at zero and 99+ above 99', (WidgetTester tester) async {
      await show(tester, Row([Badge.count(0), Badge.count(7), Badge.count(250)]));
      expect(find.text('0'), findsNothing);
      expect(find.text('7'), findsOneWidget);
      expect(find.text('99+'), findsOneWidget);
    });

    testWidgets('pinned to something, it sits on the corner where text ends', (WidgetTester tester) async {
      await show(tester, Badge.count(3, label: '3 unread', child: const fl.SizedBox(width: 40, height: 40)));
      final fl.Rect box = tester.getRect(find.byType(fl.SizedBox).last);
      final fl.Offset middle = tester.getCenter(find.text('3'));
      expect(middle.dx, closeTo(box.right, 1));
      expect(middle.dy, closeTo(box.top, 1));
    });

    testWidgets('pinned with a count of zero, only the thing itself shows', (WidgetTester tester) async {
      await show(tester, Badge.count(0, child: const Text('Inbox')));
      expect(find.text('Inbox'), findsOneWidget);
      expect(find.byType(fl.Stack), findsNothing);
    });

    testWidgets('says its label to screen readers, or its own words', (WidgetTester tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await show(
        tester,
        Row([
          const Badge('Overdue', tone: .danger),
          Badge.count(3, label: '3 unread'),
          const Badge.dot(label: 'Offline'),
        ]),
      );
      expect(find.bySemanticsLabel('Overdue'), findsOneWidget);
      expect(find.bySemanticsLabel('3 unread'), findsOneWidget);
      expect(find.bySemanticsLabel('Offline'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('its words can be read in every tone, light and dark', (WidgetTester tester) async {
      for (final Tokens tokens in <Tokens>[Tokens.light, Tokens.dark]) {
        await show(
          tester,
          const Row(wrap: true, [
            Badge('Draft'),
            Badge('New', tone: .primary),
            Badge('Overdue', tone: .danger),
            Badge('Paid', tone: .success),
            Badge('Due soon', tone: .warning),
          ]),
          tokens: tokens,
        );
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      }
    });
  });

  group('Avatar', () {
    test('takes its initials from the first and last word', () {
      expect(Avatar.initialsOf('Ada Lovelace'), 'AL');
      expect(Avatar.initialsOf('  ada   king  lovelace '), 'AL');
      expect(Avatar.initialsOf('Plato'), 'P');
      expect(Avatar.initialsOf('Élodie Ørsted'), 'ÉØ');
      expect(Avatar.initialsOf(''), '');
    });

    testWidgets('is a circle of the size asked for, with initials', (WidgetTester tester) async {
      await show(tester, const Row([Avatar('Ada Lovelace'), Avatar('Grace Hopper', size: 56)]));
      expect(find.text('AL'), findsOneWidget);
      expect(find.text('GH'), findsOneWidget);
      expect(tester.getSize(find.byType(Avatar).first), const fl.Size(40, 40));
      expect(tester.getSize(find.byType(Avatar).last), const fl.Size(56, 56));
    });

    testWidgets('keeps its initials when the picture cannot be loaded', (WidgetTester tester) async {
      await show(tester, const Avatar('Ada Lovelace', image: 'assets/no-such-picture.png'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('AL'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('says who it is to screen readers', (WidgetTester tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await show(tester, const Avatar('Ada Lovelace'));
      expect(tester.getSemantics(find.bySemanticsLabel('Ada Lovelace')), isSemantics(isImage: true));
      expect(find.bySemanticsLabel('AL'), findsNothing);
      handle.dispose();
    });
  });

  group('Callout', () {
    testWidgets('shows its message, with a heading when given', (WidgetTester tester) async {
      await show(tester, const Callout('The card was declined.', title: 'Payment failed', tone: .danger));
      expect(find.text('Payment failed'), findsOneWidget);
      expect(find.text('The card was declined.'), findsOneWidget);
      expect(find.byType(Button), findsNothing);
      expect(find.byType(Pressable), findsNothing);
      expect(tester.getSize(find.byType(Callout)).width, 400);
    });

    testWidgets('its action and its close button do what they are given', (WidgetTester tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      var acted = 0;
      var closed = 0;
      await show(
        tester,
        Callout('Your trial ends on Friday.', action: 'Upgrade', onAction: () => acted++, onDismiss: () => closed++),
      );
      await tester.tap(find.text('Upgrade'));
      expect(acted, 1);

      final Finder close = find.byWidgetPredicate((fl.Widget widget) => widget is Pressable && widget.label == 'Close');
      expect(tester.getSize(close), const fl.Size(48, 48));
      await tester.tap(close);
      expect(closed, 1);
      expect(find.semantics.byLabel('Close'), findsOne);
      expect(find.semantics.byLabel('Upgrade'), findsOne);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      handle.dispose();
    });

    testWidgets('an action with nothing to call is not shown', (WidgetTester tester) async {
      await show(tester, const Callout('Your trial ends on Friday.', action: 'Upgrade'));
      expect(find.text('Upgrade'), findsNothing);
    });

    testWidgets('can be read in every tone, light and dark', (WidgetTester tester) async {
      for (final Tokens tokens in <Tokens>[Tokens.light, Tokens.dark]) {
        await show(
          tester,
          const Column([
            Callout('Roasted on Monday.', tone: .neutral),
            Callout('Your trial ends on Friday.', title: 'Heads up'),
            Callout('The card was declined.', title: 'Payment failed', tone: .danger),
            Callout('On this device and on the server.', title: 'Saved', tone: .success),
            Callout('Two days of the trial are left.', title: 'Almost over', tone: .warning),
          ]),
          tokens: tokens,
        );
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      }
    });
  });
}
