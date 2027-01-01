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
* Folding phones: `Panes` puts one pane on each side of a fold or hinge
  that runs down the screen. Nothing else knows about a fold: `Adaptive`
  and `Grid` go by width alone, a fold across the screen is not handled,
  and the check tool and Plume cannot show a screen folded.
* A list where there is no height to fill (in a `Box` on a page that
  scrolls, or on a screen too short to leave it room) is as tall as its
  rows, and builds them all. `Scroll` keeps a long list building its rows
  as they come.
* A `Motion` that follows a scroll follows the one it is inside: a bar
  outside the scroll cannot follow it.
* Writing an app out as web pages (`featherline_html`) is a preview. What
  has no page yet is listed in [An app as web pages](web-pages.md).

## By design

* A screen takes zero or one argument. A screen that needs more takes a
  record or a small class, so its address and its argument stay one
  thing to pass and test.
