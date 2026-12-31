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
* A component has one shadow, not several, and none drawn inside it.
* What takes the room there is (a `view` that is waited for, `ListOf`,
  `Message`, `Scroll`) cannot be a child of a `Column` that is itself
  inside a scrolling `Page`: Flutter refuses to lay it out. Make it a
  child of the page itself, or wrap it in `Styled(child: ...)`.
* `Motion` cannot follow a scroll or a finger; `Pull` gives a number that
  follows a finger, for a component that does.
* Writing an app out as web pages (`featherline_html`) is a preview. What
  has no page yet is listed in [An app as web pages](web-pages.md).

## By design

* A screen takes zero or one argument. A screen that needs more takes a
  record or a small class, so its address and its argument stay one
  thing to pass and test.
