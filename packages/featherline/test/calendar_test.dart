import 'package:featherline/core.dart';
import 'package:flutter_test/flutter_test.dart';

String row(List<DateTime?> w) => w.map((d) => d == null ? '--' : d.day.toString().padLeft(2)).join(' ');

void main() {
  group('a calendar month', () {
    test('December 2026 starting on Sunday', () {
      final weeks = calendarWeeks(DateTime(2026, 12), firstWeekday: DateTime.sunday);
      expect(weeks.map(row).toList(), [
        '-- --  1  2  3  4  5',
        ' 6  7  8  9 10 11 12',
        '13 14 15 16 17 18 19',
        '20 21 22 23 24 25 26',
        '27 28 29 30 31 -- --',
      ]);
    });

    test('the same month starting on Monday', () {
      final weeks = calendarWeeks(DateTime(2026, 12, 25), firstWeekday: DateTime.monday);
      expect(weeks.first.map((d) => d?.day), [null, 1, 2, 3, 4, 5, 6]);
      expect(weeks.last.map((d) => d?.day), [28, 29, 30, 31, null, null, null]);
    });

    test('a February that fills four weeks exactly, and a leap one', () {
      expect(calendarWeeks(DateTime(2026, 2), firstWeekday: DateTime.sunday).length, 4);
      final leap = calendarWeeks(DateTime(2028, 2), firstWeekday: DateTime.monday);
      expect(leap.expand((w) => w).whereType<DateTime>().length, 29);
    });

    test('a month that needs six weeks', () {
      expect(calendarWeeks(DateTime(2026, 8), firstWeekday: DateTime.sunday).length, 6);
    });

    test('every week has seven places and every day appears once', () {
      for (var m = 1; m <= 12; m++) {
        for (var start = 1; start <= 7; start++) {
          final weeks = calendarWeeks(DateTime(2027, m), firstWeekday: start);
          expect(weeks.every((w) => w.length == 7), true);
          final days = weeks.expand((w) => w).whereType<DateTime>().map((d) => d.day).toList();
          expect(days, [for (var d = 1; d <= DateTime(2027, m + 1, 0).day; d++) d]);
          final first = weeks.first.indexWhere((d) => d != null);
          expect((start - 1 + first) % 7 + 1, DateTime(2027, m).weekday);
        }
      }
    });
  });

  group('the week in each language', () {
    tearDown(() => setLocale(null));

    test('starts on Sunday in US English and on Monday in Spanish', () {
      setLocale('en');
      expect(firstDayOfWeek(), DateTime.sunday);
      expect(weekdayInitials(), ['S', 'M', 'T', 'W', 'T', 'F', 'S']);
      expect(weekdayNames().first, 'Sunday');
      setLocale('es');
      expect(firstDayOfWeek(), DateTime.monday);
      expect(weekdayInitials().length, 7);
      expect(weekdayNames().first.toLowerCase(), 'lunes');
    });

    test('a month is named with its year', () {
      setLocale('en');
      expect(formatMonth(DateTime(2026, 12)), 'December 2026');
      setLocale('es');
      expect(formatMonth(DateTime(2026, 12)).toLowerCase(), 'diciembre de 2026');
    });
  });

  test('two moments on the same day', () {
    expect(sameDay(DateTime(2026, 12, 25, 9), DateTime(2026, 12, 25, 23)), true);
    expect(sameDay(DateTime(2026, 12, 25), DateTime(2026, 12, 26)), false);
    expect(sameDay(null, DateTime(2026)), false);
  });
}
