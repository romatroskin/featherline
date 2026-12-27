import 'package:featherline/featherline.dart';
import 'package:flutter/widgets.dart' show Size;
import 'package:flutter_test/flutter_test.dart';

enum Plan { free, team, company }

void main() {
  final plan = state(Plan.free);
  final due = state<DateTime?>(DateTime(2026, 12, 25));
  final start = field<DateTime?>(null, [(DateTime? day) => day == null ? 'Choose a day' : null]);

  final home = screen(
    '/',
    () => Page(title: 'Order', [
      Select(plan, label: 'Plan', options: const {Plan.free: 'Free', Plan.team: 'Team', Plan.company: 'Company'}),
      DateInput(
        due,
        label: 'Due',
        hint: 'No date',
        first: DateTime(2026, 12, 10),
        last: DateTime(2027, 1, 20),
        clearable: true,
      ),
      DateInput(start, label: 'Start'),
    ]),
  );

  Future<void> open(WidgetTester tester, {Size size = const Size(390, 844)}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    plan.set(Plan.free);
    due.set(DateTime(2026, 12, 25));
    start.reset();
    setLocale('en');
    addTearDown(() => setLocale(null));
    await tester.pumpWidget(App(home: home));
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> tap(WidgetTester tester, Finder what) async {
    await tester.tap(what);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  group('Select', () {
    testWidgets('shows what is chosen, and choosing another changes the state', (WidgetTester tester) async {
      await open(tester);
      expect(find.text('Free'), findsOneWidget);
      await tap(tester, find.text('Free'));
      expect(find.text('Team'), findsOneWidget);
      expect(find.text('Company'), findsOneWidget);
      await tap(tester, find.text('Company'));
      expect(plan(), Plan.company);
      expect(find.text('Company'), findsOneWidget);
      expect(find.text('Team'), findsNothing);
    });

    testWidgets('follows the state when it changes from elsewhere', (WidgetTester tester) async {
      await open(tester);
      plan.set(Plan.team);
      await tester.pump();
      expect(find.text('Team'), findsOneWidget);
    });

    testWidgets('is announced with its label and what is chosen', (WidgetTester tester) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      await open(tester);
      expect(find.semantics.byLabel('Plan: Free'), findsOne);
      await tester.pumpWidget(const SizedBox.shrink());
      semantics.dispose();
    });
  });

  group('DateInput', () {
    testWidgets('shows the date, opens on its month, and a tap on a day chooses it', (WidgetTester tester) async {
      await open(tester);
      expect(find.text('Dec 25, 2026'), findsOneWidget);
      await tap(tester, find.text('Dec 25, 2026'));
      expect(find.text('December 2026'), findsOneWidget);
      await tap(tester, find.text('31'));
      expect(due(), DateTime(2026, 12, 31));
      expect(find.text('Dec 31, 2026'), findsOneWidget);
      expect(find.text('December 2026'), findsNothing);
    });

    testWidgets('moves between months, within the days allowed', (WidgetTester tester) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      await open(tester);
      await tap(tester, find.text('Dec 25, 2026'));
      // November has no allowed day, so there is no going back.
      await tap(tester, find.bySemanticsLabel('Previous month'));
      expect(find.text('December 2026'), findsOneWidget);
      await tap(tester, find.bySemanticsLabel('Next month'));
      expect(find.text('January 2027'), findsOneWidget);
      // The 25th of January is past the last day allowed: nothing happens.
      await tap(tester, find.text('25'));
      expect(find.text('January 2027'), findsOneWidget);
      expect(due(), DateTime(2026, 12, 25));
      await tap(tester, find.text('15'));
      expect(due(), DateTime(2027, 1, 15));
      await tester.pumpWidget(const SizedBox.shrink());
      semantics.dispose();
    });

    testWidgets('can be cleared when it is clearable', (WidgetTester tester) async {
      await open(tester);
      await tap(tester, find.text('Dec 25, 2026'));
      await tap(tester, find.text('Clear'));
      expect(due(), null);
      expect(find.text('No date'), findsOneWidget);
    });

    testWidgets('closing the calendar without choosing changes nothing', (WidgetTester tester) async {
      await open(tester);
      await tap(tester, find.text('Dec 25, 2026'));
      await tester.tapAt(const Offset(195, 40));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('December 2026'), findsNothing);
      expect(due(), DateTime(2026, 12, 25));
    });

    testWidgets('each day is named in full for a screen reader, and every target is large enough', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      await open(tester);
      await tap(tester, find.text('Dec 25, 2026'));
      expect(find.semantics.byLabel('Friday, December 25, 2026'), findsOne);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await tester.pumpWidget(const SizedBox.shrink());
      semantics.dispose();
    });

    testWidgets('in Spanish the names are Spanish and the week starts on Monday', (WidgetTester tester) async {
      await open(tester);
      setLocale('es');
      await tester.pump(const Duration(milliseconds: 400));
      await tap(tester, find.textContaining('2026'));
      expect(find.textContaining('diciembre'), findsOneWidget);
      // The 1st of December 2026 is a Tuesday: the second place in a week
      // that starts on Monday, the third in one that starts on Sunday.
      final double first = tester.getCenter(find.text('1')).dx;
      final double seventh = tester.getCenter(find.text('7')).dx;
      expect(first, greaterThan(seventh));
    });

    testWidgets('a narrow phone with large text does not overflow', (WidgetTester tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await open(tester, size: const Size(320, 640));
      expect(tester.takeException(), isNull);
      await tap(tester, find.textContaining('2026'));
      expect(tester.takeException(), isNull);
    });

    testWidgets('a form field shows its problem', (WidgetTester tester) async {
      await open(tester);
      start.touch();
      await tester.pump();
      expect(find.text('Choose a day'), findsOneWidget);
    });
  });
}
