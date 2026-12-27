# Choosing from many, a date, or a time

```dart
final country = state('mx');
final due = state<DateTime?>(null);
final opens = state<Time?>(const Time(9, 0));

Select(country, label: 'Country', options: {'mx': 'Mexico', 'us': 'United States'})
DateInput(due, label: 'Due', hint: 'No date', first: DateTime.now(), clearable: true)
TimeInput(opens, label: 'Opens at', step: 15)
```

`Select` is a field that opens the list of options; use it when there are
too many for `Choose` to keep on screen. With more than eight it has a
field to narrow the list by typing.

`DateInput` opens a calendar. Its names and the day the week starts on
follow the language in effect, each day is announced in full to a screen
reader, and `first` and `last` limit what can be chosen.

`TimeInput` opens a choice of hour and minute, counted to 12 with AM and
PM or to 24 as the language does. It holds a `Time`: an hour and a minute
with no date. `opens.on(day)` puts it on a day, and `formatTimeOfDay`
writes it for people.

All three work with a form `field` and show its problem, and take
`style:` on top of the app's input style.

For a calendar of your own, the logic is in the core:
`calendarWeeks(month)`, `weekdayInitials()`, `firstDayOfWeek()`,
`formatMonth(month)` and `sameDay(a, b)`.
