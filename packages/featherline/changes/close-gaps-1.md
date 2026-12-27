* `DateRangeInput` holds a `DateRange`: two taps in a calendar choose the
  first and last day. `formatDateRange` writes one.
* `DateTimeInput` chooses a day and then a time, and holds one `DateTime`.
* `formatMoney(amount, currency, code: true)` adds the currency code, for
  currencies that share a symbol.
* A list that refreshes on a pull also refreshes on F5 or Ctrl/Cmd+R, and
  offers Refresh as an action to screen readers.
* `drawer(content)` shows a panel from the side, for a menu or filters.
