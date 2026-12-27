/// Dates, times and numbers in the language in effect. Pure Dart.
library;

import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import 'locale.dart';

bool _datesReady = false;

void _ensureDates() {
  if (!_datesReady) {
    // Loads the month and weekday names of every language. It completes
    // synchronously; the future it returns exists for older loading schemes.
    initializeDateFormatting();
    _datesReady = true;
  }
}

/// The language to format in: the one in effect if formatting data exists
/// for it, else its base language, else English.
String _locale(bool Function(String) exists) {
  final String tag = Intl.canonicalizedLocale(currentLocale());
  if (exists(tag)) {
    return tag;
  }
  final String language = tag.split('_').first;
  return exists(language) ? language : 'en';
}

String _dateLocale() {
  _ensureDates();
  return _locale(DateFormat.localeExists);
}

String _numberLocale() => _locale(NumberFormat.localeExists);

/// How much of a date to show.
enum DateStyle {
  /// Digits only, such as 12/25/2026.
  short,

  /// An abbreviated month, such as Dec 25, 2026.
  medium,

  /// The month in full, such as December 25, 2026.
  long,

  /// With the weekday, such as Friday, December 25, 2026.
  full,
}

/// A date in the language and conventions in effect.
///
/// ```dart
/// formatDate(due)                 // Dec 25, 2026  ·  25 dic 2026
/// formatDate(due, style: .full)   // Friday, December 25, 2026
/// ```
String formatDate(DateTime date, {DateStyle style = DateStyle.medium}) {
  final String locale = _dateLocale();
  final DateFormat format = switch (style) {
    DateStyle.short => DateFormat.yMd(locale),
    DateStyle.medium => DateFormat.yMMMd(locale),
    DateStyle.long => DateFormat.yMMMMd(locale),
    DateStyle.full => DateFormat.yMMMMEEEEd(locale),
  };
  return format.format(date);
}

/// A time of day, in 12 or 24 hours as the language in effect prefers.
String formatTime(DateTime time) => DateFormat.jm(_dateLocale()).format(time);

/// A date and a time of day together.
String formatDateTime(DateTime moment, {DateStyle style = DateStyle.medium}) =>
    '${formatDate(moment, style: style)} ${formatTime(moment)}';

/// A number with the grouping and decimal marks of the language in effect.
/// With [decimals] it always shows that many decimal places.
///
/// ```dart
/// formatNumber(1234567.5)              // 1,234,567.5  ·  1.234.567,5
/// formatNumber(3, decimals: 2)         // 3.00
/// ```
String formatNumber(num value, {int? decimals}) {
  final String locale = _numberLocale();
  if (decimals == null) {
    return NumberFormat.decimalPattern(locale).format(value);
  }
  return NumberFormat.decimalPatternDigits(locale: locale, decimalDigits: decimals).format(value);
}

/// An amount of money in [currency], a three-letter code such as `USD`,
/// `MXN` or `EUR`, written as the language in effect writes it.
///
/// Several currencies share a symbol: US, Canadian and Mexican dollars are
/// all written `$`. Where more than one of them can appear, pass
/// `code: true` to add the code, as in `$1,234.50 MXN`.
String formatMoney(num amount, String currency, {bool code = false}) {
  final String written = NumberFormat.simpleCurrency(locale: _numberLocale(), name: currency).format(amount);
  return code && !written.contains(currency) ? '$written $currency' : written;
}

/// A run of days from [start] to [end], both included. What a
/// `DateRangeInput` holds.
class DateRange {
  /// The days from [start] to [end]. Times of day are dropped, and the two
  /// are put in order.
  DateRange(DateTime start, DateTime end)
    : start = _dayOf(start.isAfter(end) ? end : start),
      end = _dayOf(start.isAfter(end) ? start : end);

  static DateTime _dayOf(DateTime moment) => DateTime(moment.year, moment.month, moment.day);

  /// The first day.
  final DateTime start;

  /// The last day.
  final DateTime end;

  /// How many days the range covers: one when it starts and ends on the
  /// same day.
  int get days =>
      DateTime.utc(end.year, end.month, end.day).difference(DateTime.utc(start.year, start.month, start.day)).inDays +
      1;

  /// Whether [moment] falls on one of the days.
  bool contains(DateTime moment) {
    final DateTime day = _dayOf(moment);
    return !day.isBefore(start) && !day.isAfter(end);
  }

  @override
  bool operator ==(Object other) => other is DateRange && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() => '${start.toIso8601String().substring(0, 10)}/${end.toIso8601String().substring(0, 10)}';
}

/// A range of days as the language in effect writes dates, such as
/// `Dec 24, 2026 – Dec 29, 2026`.
String formatDateRange(DateRange range, {DateStyle style = DateStyle.medium}) => sameDay(range.start, range.end)
    ? formatDate(range.start, style: style)
    : '${formatDate(range.start, style: style)} \u2013 ${formatDate(range.end, style: style)}';

/// A fraction as a percentage: 0.25 becomes 25%.
String formatPercent(num fraction) => NumberFormat.percentPattern(_numberLocale()).format(fraction);

/// A large number shortened, such as 1.2K or 3.4M.
String formatCompact(num value) => NumberFormat.compact(locale: _numberLocale()).format(value);

/// The days of [month] laid out in weeks, for a calendar. Each week has
/// seven places, starting on [firstWeekday] (1 for Monday to 7 for Sunday,
/// as in [DateTime.weekday]); a place outside the month is null.
///
/// ```dart
/// calendarWeeks(DateTime(2026, 12), firstWeekday: DateTime.sunday)
/// // [[null, null, Dec 1, Dec 2, Dec 3, Dec 4, Dec 5], [Dec 6, ...], ...]
/// ```
List<List<DateTime?>> calendarWeeks(DateTime month, {int? firstWeekday}) {
  final int startOn = firstWeekday ?? firstDayOfWeek();
  final DateTime first = DateTime(month.year, month.month);
  final int days = DateTime(month.year, month.month + 1, 0).day;
  final int lead = (first.weekday - startOn) % 7;
  final List<DateTime?> places = <DateTime?>[
    for (int i = 0; i < lead; i++) null,
    for (int day = 1; day <= days; day++) DateTime(month.year, month.month, day),
  ];
  while (places.length % 7 != 0) {
    places.add(null);
  }
  return <List<DateTime?>>[for (int i = 0; i < places.length; i += 7) places.sublist(i, i + 7)];
}

/// The day a week starts on in the language and region in effect: 1 for
/// Monday to 7 for Sunday.
int firstDayOfWeek() {
  // intl counts from Monday as 0.
  final int index = DateFormat.E(_dateLocale()).dateSymbols.FIRSTDAYOFWEEK;
  return index + 1;
}

/// The seven weekdays in a letter or two each, in the order a week runs
/// starting on [firstWeekday], for the top of a calendar.
List<String> weekdayInitials({int? firstWeekday}) {
  final int startOn = firstWeekday ?? firstDayOfWeek();
  // intl lists them from Sunday.
  final List<String> names = DateFormat.E(_dateLocale()).dateSymbols.STANDALONENARROWWEEKDAYS;
  return <String>[for (int i = 0; i < 7; i++) names[(startOn + i) % 7]];
}

/// The seven weekdays by their full names, in the same order as
/// [weekdayInitials].
List<String> weekdayNames({int? firstWeekday}) {
  final int startOn = firstWeekday ?? firstDayOfWeek();
  final List<String> names = DateFormat.E(_dateLocale()).dateSymbols.STANDALONEWEEKDAYS;
  return <String>[for (int i = 0; i < 7; i++) names[(startOn + i) % 7]];
}

/// A month with its year: December 2026.
String formatMonth(DateTime month) => DateFormat.yMMMM(_dateLocale()).format(month);

/// Whether two moments fall on the same day.
bool sameDay(DateTime? a, DateTime? b) =>
    a != null && b != null && a.year == b.year && a.month == b.month && a.day == b.day;

/// A time of day: an hour from 0 to 23 and a minute from 0 to 59, with no
/// date and no time zone. What a time field holds.
///
/// ```dart
/// const opens = Time(9, 30);
/// opens.on(DateTime(2026, 12, 25))   // 25 December 2026 at 09:30
/// Time.of(DateTime.now())
/// formatTime(opens.on(today))        // 9:30 AM  ·  9:30
/// ```
class Time implements Comparable<Time> {
  /// A time of day at [hour] (0 to 23) and [minute] (0 to 59).
  const Time(this.hour, this.minute)
    : assert(hour >= 0 && hour < 24, 'An hour is from 0 to 23'),
      assert(minute >= 0 && minute < 60, 'A minute is from 0 to 59');

  /// The time of day of [moment].
  Time.of(DateTime moment) : hour = moment.hour, minute = moment.minute;

  /// Reads what [toString] writes: `09:30`. Null when [text] is not a time.
  static Time? tryParse(String text) {
    final RegExpMatch? match = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(text.trim());
    if (match == null) {
      return null;
    }
    final int hour = int.parse(match[1]!);
    final int minute = int.parse(match[2]!);
    return hour < 24 && minute < 60 ? Time(hour, minute) : null;
  }

  /// The hour, from 0 to 23.
  final int hour;

  /// The minute, from 0 to 59.
  final int minute;

  /// Minutes since midnight.
  int get minutes => hour * 60 + minute;

  /// This time of day on the day of [date].
  DateTime on(DateTime date) => DateTime(date.year, date.month, date.day, hour, minute);

  @override
  int compareTo(Time other) => minutes.compareTo(other.minutes);

  /// Whether this time is earlier in the day than [other].
  bool operator <(Time other) => minutes < other.minutes;

  /// Whether this time is later in the day than [other].
  bool operator >(Time other) => minutes > other.minutes;

  @override
  bool operator ==(Object other) => other is Time && other.minutes == minutes;

  @override
  int get hashCode => minutes;

  /// `09:30`, the same in every language: for saving and sending.
  @override
  String toString() => '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
}

/// A time of day as the language in effect writes it: `9:30 AM` or `9:30`.
String formatTimeOfDay(Time time) => formatTime(time.on(DateTime(2000)));

/// Whether the language in effect counts hours to 12 with AM and PM.
bool usesTwelveHours() => DateFormat.jm(_dateLocale()).pattern?.contains('a') ?? false;

/// The words for the two halves of the day in the language in effect:
/// AM and PM.
List<String> dayHalves() => DateFormat.jm(_dateLocale()).dateSymbols.AMPMS;

/// The hour, from 0 to 23, for an hour on a 12-hour clock in the morning
/// ([afternoon] false) or after noon. Twelve in the morning is midnight.
int hourFromTwelve(int hour, {required bool afternoon}) => (hour % 12) + (afternoon ? 12 : 0);
