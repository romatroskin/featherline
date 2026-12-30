# Known gaps

What this version does not do. Read it before relying on Featherline for an app.

* `Markdown` reads the common HTML but does not follow sizes, colours or
  alignment. It does not turn `@name` or `#123` into links, since where
  they lead depends on the app; a footnote's mark is not a link to its
  note. Words in `<sub>` and `<sup>` are set smaller, not lowered or
  raised; numbers are.
* `Input` has no magnifier while dragging a handle or the caret.
* No background work. Push notifications are delivered on iOS, Android and
  macOS; not yet on the web or Windows, and a push is not handled while
  the app is closed until the user taps it.
* A download or an upload that stops starts over; it does not go on from
  where it stopped. Neither goes on while the app is in the background.

## By design

* A screen takes zero or one argument. A screen that needs more takes a
  record or a small class, so its address and its argument stay one
  thing to pass and test.
