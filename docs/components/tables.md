# Tables

Values in rows and columns with a heading for each column: orders,
members, results.

```dart
DataTable(
  orders,
  label: texts().orders,
  columns: [
    DataColumn(texts().customer, (o) => Text(o.customer), sortBy: (o) => o.customer),
    DataColumn(texts().placed, (o) => Text(formatDate(o.placed)), sortBy: (o) => o.placed),
    DataColumn(texts().total, (o) => Text(formatMoney(o.total, 'USD')), end: true, sortBy: (o) => o.total),
  ],
  onTap: (o) => orderScreen.go(o.id)(),
  empty: texts().noOrders,
)
```

A `DataColumn` is a heading and a function that builds what the column
shows for one item, so a cell can hold anything: text, a pill, a switch.

| Argument | |
|---|---|
| `label:` | what a screen reader says the table is; not shown |
| `columns:` | from the start of a row to its end |
| `onTap:` | what a tap on a row does; without it rows are plain content |
| `empty:` | shown under the headings when there are no items |

| On a column | |
|---|---|
| `end: true` | aligns the column to the end of its cells, as numbers and amounts are |
| `sortBy:` | what the column sorts by; a tap on the heading sorts, a second tap reverses |

## Width

Columns are as wide as their content needs and share what room is left.
When they need more room than there is, the table scrolls sideways
rather than squeezing its columns.

## Sorting

Sorting orders the rows on screen; the list you gave is not changed.
`sortBy` returns anything that can be compared: a `String`, a number, a
`DateTime`. A table of data that loads page by page should be sorted by
the server instead, since the table only has the pages loaded so far.

## When to use one

A table earns its place when people compare values down a column. On a
phone, where three columns barely fit, a list of
[`Tile`s](text-buttons-and-rows.md) usually reads better; use
[`Adaptive`](layout.md) to show a list when compact and a table when
there is room.

It lays out every row to size its columns, so it is for tens or hundreds
of rows, not thousands.
