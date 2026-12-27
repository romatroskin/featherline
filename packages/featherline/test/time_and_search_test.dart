import 'package:featherline/featherline.dart';
import 'package:flutter/semantics.dart' show SemanticsAction;
import 'package:flutter/widgets.dart' show EditableText, Offset, Size, ValueKey;
import 'package:flutter_test/flutter_test.dart';

void main() {
  final opens = state<Time?>(const Time(9, 30));
  final country = state('mx');
  const Map<String, String> countries = <String, String>{
    'ar': 'Argentina',
    'bo': 'Bolivia',
    'br': 'Brazil',
    'cl': 'Chile',
    'co': 'Colombia',
    'cr': 'Costa Rica',
    'cu': 'Cuba',
    'ec': 'Ecuador',
    'mx': 'Mexico',
    'pe': 'Peru',
    'uy': 'Uruguay',
    've': 'Venezuela',
  };

  Future<void> open(WidgetTester tester, String locale) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    opens.set(const Time(9, 30));
    country.set('mx');
    setLocale(locale);
    addTearDown(() => setLocale(null));
    final home = screen(
      '/',
      () => Page(title: 'Shop', [
        TimeInput(opens, label: 'Opens at', step: 15, clearable: true),
        Select(country, label: 'Country', options: countries),
        Select(country, label: 'Short', options: const {'mx': 'Mexico', 'pe': 'Peru'}),
      ]),
    );
    await tester.pumpWidget(App(home: home));
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> tap(WidgetTester tester, Finder what) async {
    await tester.tap(what);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  /// Turns a wheel on by [rows] values (back for a negative number).
  Future<void> turn(WidgetTester tester, String wheel, int rows) async {
    await tester.drag(find.byKey(ValueKey<String>(wheel)), Offset(0, -44.0 * rows));
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  group('TimeInput', () {
    testWidgets('in English: three wheels, and turning them from 9:30 AM makes 2:45 PM', (WidgetTester tester) async {
      await open(tester, 'en');
      expect(find.textContaining('9:30'), findsOneWidget);
      await tap(tester, find.textContaining('9:30'));
      expect(find.byKey(const ValueKey<String>('half')), findsOneWidget);
      await turn(tester, 'hour', 5); // 9, 10, 11, 12, 1, 2
      await turn(tester, 'half', 1); // AM to PM
      await turn(tester, 'minute', 1); // 30 to 45
      await tap(tester, find.text('OK'));
      expect(opens(), const Time(14, 45));
      expect(find.textContaining('2:45'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('twelve in the morning is midnight, twelve after noon is noon', (WidgetTester tester) async {
      await open(tester, 'en');
      await tap(tester, find.textContaining('9:30'));
      await turn(tester, 'hour', 3); // 9 to 12
      await tap(tester, find.text('OK'));
      expect(opens(), const Time(0, 30));
      await tap(tester, find.textContaining('12:30'));
      await turn(tester, 'half', 1);
      await tap(tester, find.text('OK'));
      expect(opens(), const Time(12, 30));
    });

    testWidgets('the hours come round again, and the halves of the day do not', (WidgetTester tester) async {
      await open(tester, 'en');
      await tap(tester, find.textContaining('9:30'));
      await turn(tester, 'hour', -10); // back from 9 past 12 to 11
      await turn(tester, 'half', -3); // already AM: stays
      await tap(tester, find.text('OK'));
      expect(opens(), const Time(11, 30));
    });

    testWidgets('in Spanish: hours run to 23 and there is no AM or PM', (WidgetTester tester) async {
      await open(tester, 'es');
      await tap(tester, find.text('9:30'));
      expect(find.byKey(const ValueKey<String>('half')), findsNothing);
      await turn(tester, 'hour', 12); // 9 to 21
      await turn(tester, 'minute', 2); // 30, 45, 00
      await tap(tester, find.text('Aceptar'));
      expect(opens(), const Time(21, 0));
    });

    testWidgets('a tap on a value next to the middle turns the wheel to it', (WidgetTester tester) async {
      await open(tester, 'en');
      await tap(tester, find.textContaining('9:30'));
      final Offset middle = tester.getCenter(find.byKey(const ValueKey<String>('hour')));
      await tester.tapAt(middle + const Offset(0, 44));
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tap(tester, find.text('OK'));
      expect(opens(), const Time(10, 30));
    });

    testWidgets('only the minutes of its step are offered, and it can be cleared', (WidgetTester tester) async {
      await open(tester, 'en');
      await tap(tester, find.textContaining('9:30'));
      expect(find.text('15'), findsWidgets);
      expect(find.text('20'), findsNothing);
      await tap(tester, find.text('Clear'));
      expect(opens(), null);
    });

    testWidgets('closing it without OK changes nothing', (WidgetTester tester) async {
      await open(tester, 'en');
      await tap(tester, find.textContaining('9:30'));
      await turn(tester, 'hour', 2);
      await tester.tapAt(const Offset(195, 30));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(opens(), const Time(9, 30));
    });

    testWidgets('each wheel is named, says its value, and can be turned by a screen reader', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      await open(tester, 'en');
      await tap(tester, find.textContaining('9:30'));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      final Finder hour = find.byKey(const ValueKey<String>('hour'));
      expect(
        tester.getSemantics(hour),
        isSemantics(label: 'Hour', value: '9', hasIncreaseAction: true, hasDecreaseAction: true),
      );
      tester.getSemantics(hour).owner!.performAction(tester.getSemantics(hour).id, SemanticsAction.increase);
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(tester.getSemantics(hour), isSemantics(label: 'Hour', value: '10'));
      await tester.pumpWidget(const SizedBox.shrink());
      semantics.dispose();
    });

    testWidgets('fits a narrow phone with large text', (WidgetTester tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await open(tester, 'en');
      tester.view.physicalSize = const Size(320, 640);
      await tester.pump(const Duration(milliseconds: 300));
      await tap(tester, find.textContaining('9:30'));
      expect(tester.takeException(), isNull);
    });
  });

  group('Select with many options', () {
    testWidgets('has a field that narrows the list as you type', (WidgetTester tester) async {
      await open(tester, 'en');
      await tap(tester, find.text('Mexico').first);
      expect(find.text('Search'), findsOneWidget);
      expect(find.text('Argentina'), findsOneWidget);
      await tester.enterText(find.byType(EditableText), 'co');
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Colombia'), findsOneWidget);
      expect(find.text('Costa Rica'), findsOneWidget);
      // Mexico has "co" in it too.
      expect(find.text('Argentina'), findsNothing);
      await tap(tester, find.text('Colombia'));
      expect(country(), 'co');
    });

    testWidgets('says so when nothing matches, and starts empty the next time', (WidgetTester tester) async {
      await open(tester, 'en');
      await tap(tester, find.text('Mexico').first);
      await tester.enterText(find.byType(EditableText), 'zz');
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Nothing here yet'), findsOneWidget);
      await tester.tapAt(const Offset(195, 30));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tap(tester, find.text('Mexico').first);
      expect(find.text('Argentina'), findsOneWidget);
    });

    testWidgets('a short list has no search field', (WidgetTester tester) async {
      await open(tester, 'en');
      await tap(tester, find.text('Mexico').last);
      expect(find.text('Search'), findsNothing);
      expect(find.text('Peru'), findsOneWidget);
    });
  });
}
