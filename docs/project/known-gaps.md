# Known gaps

What this version does not do. Read it before relying on Featherline for an app.

* `Markdown` does not highlight code by language or read HTML tags,
  footnotes and `@name` or `#123` references.
* `Input` has no magnifier while dragging a handle or the caret.
* The theme has no success or warning colours, so `Badge` and `Callout`
  have no tones for them.
* No background work. Push notifications are delivered on iOS, Android and
  macOS; not yet on the web or Windows, and a push is not handled while
  the app is closed until the user taps it.
* An upload is held in memory while it is sent, and there is no download
  to a file with progress.
* A list filtered with `where:` down to no rows does not load its next
  page by itself.

## By design

* A screen takes zero or one argument. A screen that needs more takes a
  record or a small class, so its address and its argument stay one
  thing to pass and test.
