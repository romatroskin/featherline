import 'package:featherline/featherline.dart';
import 'package:flutter/semantics.dart' show SemanticsNode;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show Offset, Size, ValueKey;
import 'package:flutter_test/flutter_test.dart';

void main() {
  final stay = state<DateRange?>(DateRange(DateTime(2026, 12, 10), DateTime(2026, 12, 12)));
  final trip = field<DateRange?>(null, [(DateRange? range) => range == null ? 'Choose the days' : null]);
  final starts = state<DateTime?>(DateTime(2026, 12, 25, 9, 30));

  final home = screen(
    '/',
    () => Page(title: 'Booking', [
      DateRangeInput(stay, label: 'Stay', hint: 'No days', clearable: true),
      DateRangeInput(trip, label: 'Trip'),
      DateTimeInput(starts, label: 'Starts', hint: 'Not set', step: 15, clearable: true),
    ]),
  );

  Future<void> open(WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    stay.set(DateRange(DateTime(2026, 12, 10), DateTime(2026, 12, 12)));
    trip.reset();
    starts.set(DateTime(2026, 12, 25, 9, 30));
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

  group('DateRangeInput', () {
    testWidgets('shows the range, and two taps choose another', (tester) async {
      await open(tester);
      expect(find.text('Dec 10, 2026 \u2013 Dec 12, 2026'), findsOneWidget);
      await tap(tester, find.text('Dec 10, 2026 \u2013 Dec 12, 2026'));
      expect(find.text('December 2026'), findsOneWidget);

      await tap(tester, find.text('20'));
      // The first tap starts the range; the calendar stays open.
      expect(find.text('December 2026'), findsOneWidget);
      expect(stay(), DateRange(DateTime(2026, 12, 10), DateTime(2026, 12, 12)));

      await tap(tester, find.text('24'));
      expect(find.text('December 2026'), findsNothing);
      expect(stay(), DateRange(DateTime(2026, 12, 20), DateTime(2026, 12, 24)));
      expect(find.text('Dec 20, 2026 \u2013 Dec 24, 2026'), findsOneWidget);
    });

    testWidgets('the two taps can come in either order, and the same day twice is one day', (tester) async {
      await open(tester);
      await tap(tester, find.text('Dec 10, 2026 \u2013 Dec 12, 2026'));
      await tap(tester, find.text('24'));
      await tap(tester, find.text('20'));
      expect(stay(), DateRange(DateTime(2026, 12, 20), DateTime(2026, 12, 24)));

      await tap(tester, find.text('Dec 20, 2026 \u2013 Dec 24, 2026'));
      await tap(tester, find.text('15'));
      await tap(tester, find.text('15'));
      expect(stay()!.days, 1);
      expect(find.text('Dec 15, 2026'), findsOneWidget);
    });

    testWidgets('closing after one tap changes nothing, and it can be cleared', (tester) async {
      await open(tester);
      await tap(tester, find.text('Dec 10, 2026 \u2013 Dec 12, 2026'));
      await tap(tester, find.text('20'));
      await tester.tapAt(const Offset(195, 40));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(stay(), DateRange(DateTime(2026, 12, 10), DateTime(2026, 12, 12)));

      await tap(tester, find.text('Dec 10, 2026 \u2013 Dec 12, 2026'));
      await tap(tester, find.text('Clear'));
      expect(stay(), null);
      expect(find.text('No days'), findsOneWidget);
    });

    testWidgets('a form field shows its error under the field', (tester) async {
      await open(tester);
      expect(find.text('Choose the days'), findsNothing);
      trip.touch();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Choose the days'), findsOneWidget);
    });
  });

  group('DateTimeInput', () {
    testWidgets('a day and then a time give one moment', (tester) async {
      await open(tester);
      expect(find.textContaining('Dec 25, 2026 9:30'), findsOneWidget);
      await tap(tester, find.textContaining('Dec 25, 2026 9:30'));
      await tap(tester, find.text('28'));
      // The wheels follow the calendar, starting from the time it had.
      expect(find.textContaining('9:30'), findsWidgets);
      await tester.drag(find.byKey(const ValueKey<String>('minute')), const Offset(0, -44));
      await tester.pump(const Duration(milliseconds: 500));
      await tap(tester, find.text('OK'));
      expect(starts(), DateTime(2026, 12, 28, 9, 45));
      expect(find.textContaining('Dec 28, 2026 9:45'), findsOneWidget);
    });

    testWidgets('closing the wheels without OK keeps what was there', (tester) async {
      await open(tester);
      await tap(tester, find.textContaining('Dec 25, 2026 9:30'));
      await tap(tester, find.text('28'));
      await tester.tapAt(const Offset(195, 40));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(starts(), DateTime(2026, 12, 25, 9, 30));
    });

    testWidgets('it can be cleared from the calendar', (tester) async {
      await open(tester);
      await tap(tester, find.textContaining('Dec 25, 2026 9:30'));
      await tap(tester, find.text('Clear'));
      expect(starts(), null);
      expect(find.text('Not set'), findsOneWidget);
    });
  });

  group('refreshing without pulling', () {
    testWidgets('F5 reloads a list, and a screen reader is offered the same', (tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      var loads = 0;
      final items = paged<String, int>((cursor) async {
        loads++;
        return Chunk(['One', 'Two']);
      });
      addTearDown(items.dispose);
      final list = screen('/', () => Page(title: 'Things', [items.list((String item) => Tile(item, onTap: () {}))]));
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(App(home: list));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('One'), findsOneWidget);
      expect(loads, 1);

      bool offersAnAction = false;
      for (SemanticsNode? node = tester.getSemantics(find.text('One')); node != null; node = node.parent) {
        offersAnAction = offersAnAction || (node.getSemanticsData().customSemanticsActionIds?.isNotEmpty ?? false);
      }
      expect(offersAnAction, true, reason: 'the list offers Refresh as an action');

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.f5);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      expect(loads, 2);
      handle.dispose();
    });
  });
}
