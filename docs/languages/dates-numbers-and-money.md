# Dates, numbers and money

Values are written the way the user's language and region write them.

```dart
formatDate(due)                    // Dec 25, 2026           ·  25 dic 2026
formatDate(due, style: .short)     // 12/25/2026             ·  25/12/2026
formatDate(due, style: .full)      // Friday, December 25, 2026
formatTime(due)                    // 2:05 PM                ·  14:05
formatDateTime(due)                // Dec 25, 2026 2:05 PM
formatNumber(1234567.5)            // 1,234,567.5            ·  1.234.567,5
formatNumber(3.14159, decimals: 2) // 3.14
formatMoney(1234.5, 'EUR')         // €1,234.50              ·  1.234,50 €
formatPercent(0.25)                // 25%
formatCompact(1234567)             // 1.23M
```

They follow the language in effect, including regional differences
(Mexico and Spain write numbers differently), and a screen that uses
them is drawn again when the language changes. A language without
formatting data falls back to English.

## Styles of date

| `style:` | |
|---|---|
| `.short` | digits only: 12/25/2026 |
| `.medium` | the default: Dec 25, 2026 |
| `.long` | December 25, 2026 |
| `.full` | with the weekday: Friday, December 25, 2026 |

## A time of day

`Time(14, 5)` is a time without a date, which is what
[`TimeInput`](../components/choosing-from-many-a-date-or-a-time.md)
holds. `formatTimeOfDay(time)` writes it, and `time.on(day)` puts it on
a date.

## Limits

`formatMoney` writes the currency's symbol only, so US and Mexican
dollars both show as `$`. Where the two can meet, write the code beside
the amount yourself.

Texts in several languages are covered in [Languages](languages.md).
