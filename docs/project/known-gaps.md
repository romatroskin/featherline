# Known gaps

What this version does not do. Read it before relying on Featherline for an app.

* `Markdown` reads the common HTML but does not follow sizes or colours.
* Work in the background is `featherline_background`: a call under way
  gets time to finish, and tasks run later, at a moment the system picks.
  Nothing runs at a set time, and a large transfer is not carried on
  while the app is closed.
* Push notifications are delivered on iOS, Android and macOS; not yet on
  the web or Windows, and a push is not handled while the app is closed
  until the user taps it.
* An upload that stops starts over: going on with one needs a server that
  takes a file in parts, and there is no one way servers do that. (A
  download goes on from where it stopped.)
* Folding phones: `Panes` puts one pane on each side of a fold or hinge
  that runs down the screen. Nothing else knows about a fold: `Adaptive`
  and `Grid` go by width alone, a fold across the screen is not handled,
  and the check tool and Plume cannot show a screen folded.
* A list where there is no height to fill (in a `Box` on a page that
  scrolls, or on a screen too short to leave it room) is as tall as its
  rows, and builds them all. `Scroll` keeps a long list building its rows
  as they come.
* Writing an app out as web pages (`featherline_html`) is a preview. What
  has no page yet is listed in [An app as web pages](web-pages.md).

## By design

* A screen takes zero or one argument. A screen that needs more takes a
  record or a small class, so its address and its argument stay one
  thing to pass and test.
