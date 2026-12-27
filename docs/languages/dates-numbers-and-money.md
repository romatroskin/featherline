# Dates, numbers and money

```dart
formatDate(due)                 // Dec 25, 2026    ·  25 dic 2026
formatDate(due, style: .full)   // Friday, December 25, 2026
formatTime(due)                 // 2:05 PM         ·  14:05
formatNumber(1234567.5)         // 1,234,567.5     ·  1.234.567,5
formatMoney(1234.5, 'EUR')      // €1,234.50       ·  1.234,50 €
formatPercent(0.25)             // 25%
formatCompact(1234567)          // 1.23M
```

They follow the language in effect, including regional differences (Mexico
and Spain write numbers differently), and update when it changes. A
language without formatting data falls back to English.
