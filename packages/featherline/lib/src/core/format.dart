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
String formatMoney(num amount, String currency) =>
    NumberFormat.simpleCurrency(locale: _numberLocale(), name: currency).format(amount);

/// A fraction as a percentage: 0.25 becomes 25%.
String formatPercent(num fraction) => NumberFormat.percentPattern(_numberLocale()).format(fraction);

/// A large number shortened, such as 1.2K or 3.4M.
String formatCompact(num value) => NumberFormat.compact(locale: _numberLocale()).format(value);
