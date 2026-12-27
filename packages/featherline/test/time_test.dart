import 'package:featherline/core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => setLocale(null));

  test('a time of day has an hour and a minute, and falls on any day', () {
    const opens = Time(9, 30);
    expect(opens.minutes, 570);
    expect(opens.on(DateTime(2026, 12, 25, 18)), DateTime(2026, 12, 25, 9, 30));
    expect(Time.of(DateTime(2026, 1, 1, 23, 59)), const Time(23, 59));
  });

  test('times compare by the clock', () {
    expect(const Time(9, 30) < const Time(10, 0), true);
    expect(const Time(9, 30) > const Time(9, 29), true);
    expect(const Time(9, 30) == const Time(9, 30), true);
    final times = [const Time(18, 0), const Time(7, 15), const Time(12, 0)]..sort();
    expect(times.map((t) => '$t'), ['07:15', '12:00', '18:00']);
  });

  test('it is written the same in every language for saving, and read back', () {
    expect('${const Time(7, 5)}', '07:05');
    expect(Time.tryParse('07:05'), const Time(7, 5));
    expect(Time.tryParse('7:05'), const Time(7, 5));
    expect(Time.tryParse('24:00'), null);
    expect(Time.tryParse('12:60'), null);
    expect(Time.tryParse('noon'), null);
  });

  test('and for people, as their language writes it', () {
    setLocale('en');
    expect(formatTimeOfDay(const Time(14, 30)).replaceAll('\u202f', ' '), '2:30 PM');
    expect(usesTwelveHours(), true);
    expect(dayHalves(), ['AM', 'PM']);
    setLocale('es');
    expect(formatTimeOfDay(const Time(14, 30)), '14:30');
    expect(usesTwelveHours(), false);
  });

  test('an hour on a 12-hour clock becomes an hour of the day', () {
    expect(hourFromTwelve(12, afternoon: false), 0);
    expect(hourFromTwelve(1, afternoon: false), 1);
    expect(hourFromTwelve(11, afternoon: false), 11);
    expect(hourFromTwelve(12, afternoon: true), 12);
    expect(hourFromTwelve(1, afternoon: true), 13);
    expect(hourFromTwelve(11, afternoon: true), 23);
  });

  test('a range of days counts both ends and puts them in order', () {
    final stay = DateRange(DateTime(2026, 12, 29, 15), DateTime(2026, 12, 24, 9));
    expect(stay.start, DateTime(2026, 12, 24));
    expect(stay.end, DateTime(2026, 12, 29));
    expect(stay.days, 6);
    expect(stay.contains(DateTime(2026, 12, 24)), true);
    expect(stay.contains(DateTime(2026, 12, 29, 23, 59)), true);
    expect(stay.contains(DateTime(2026, 12, 30)), false);
    expect(DateRange(DateTime(2026, 3, 1), DateTime(2026, 3, 1)).days, 1);
    expect(stay, DateRange(DateTime(2026, 12, 24), DateTime(2026, 12, 29)));
    expect('$stay', '2026-12-24/2026-12-29');
  });

  test('a range crossing the day the clocks change still counts whole days', () {
    expect(DateRange(DateTime(2026, 3, 7), DateTime(2026, 3, 9)).days, 3);
    expect(DateRange(DateTime(2026, 10, 31), DateTime(2026, 11, 2)).days, 3);
  });

  test('a range is written as two dates, or one when it is a single day', () {
    setLocale('en');
    expect(
      formatDateRange(DateRange(DateTime(2026, 12, 24), DateTime(2026, 12, 29))),
      'Dec 24, 2026 \u2013 Dec 29, 2026',
    );
    expect(formatDateRange(DateRange(DateTime(2026, 12, 24), DateTime(2026, 12, 24))), 'Dec 24, 2026');
  });

  test('money can carry its currency code where a symbol is shared', () {
    setLocale('en');
    expect(formatMoney(1234.5, 'MXN'), r'$1,234.50');
    expect(formatMoney(1234.5, 'MXN', code: true), r'$1,234.50 MXN');
    expect(formatMoney(1234.5, 'USD', code: true), r'$1,234.50 USD');
    expect(formatMoney(1234.5, 'EUR', code: true), '\u20ac1,234.50 EUR');
  });
}
