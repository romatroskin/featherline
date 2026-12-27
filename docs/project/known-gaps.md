# Known gaps

What this version does not do. Read it before relying on Featherline for an app.

* `Markdown` does not select or copy text, highlight code by language,
  or read HTML tags, footnotes and `@name` or `#123` references.
* `Input` has no magnifier while dragging a handle or the caret.
* No push notifications or background work.
* `formatMoney` writes the currency symbol only, so US and Mexican dollars
  both show as `$`.
* Pull-to-refresh is a gesture only; there is no button for people who
  cannot perform it, except on an empty list.
* No range of dates, and no field for a date and a time together.
* A resource lives as long as the app. There is no per-key cache with
  eviction yet.
* Screens take zero or one argument.
* No data table, drawer, snackbar or tabs inside a page.
* The server client cannot cancel a request or report upload progress.
