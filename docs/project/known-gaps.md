# Known gaps

What this version does not do. Read it before relying on Featherline for an app.

* `Markdown` follows a colour or a size asked for among words
  (`<font>`, `<big>`, `<small>`, a `style`), not one set on a whole
  paragraph or heading, and no background colour.
* Work in the background is `featherline_background`: a call under way
  gets time to finish, and tasks run later, at a moment the system picks.
  Nothing runs at a set time, and a large transfer is not carried on
  while the app is closed.
* Push notifications are delivered on iOS, Android and macOS; not yet on
  the web or Windows. A push does work while the app is closed with
  Firebase (`whenClosed`); not yet with the Apple or OneSignal carriers.
* An upload goes on from where it stopped with a server that takes a
  file in parts by the tus protocol (`uploadInParts`). One sent as a form
  (`upload`) starts over. (A download goes on from where it stopped.)
* Folding phones: `Panes` puts a pane on each side of a fold or hinge, a
  dialog opens on one side of it, and `Fold.of(context)` tells an app's
  own layout where it is. `Adaptive` and `Grid` still go by width alone,
  `Panes` parts at a fold across the screen only where it has a height
  to fill, and a sheet, a drawer and a toast span a fold.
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

## To check on devices before 0.7

Written and tested, but not yet seen on the device that matters:

* A Firebase push running `whenClosed` on a device, Android and iOS: it
  is tested with Firebase played by the test.
* A task asked for with `soon` on a real iPhone. (One asked for with
  `every` has been seen to run there, started from Xcode's debugger; and
  on a real Android phone by itself.) How often iOS runs one when left to
  itself has not been watched.
* A call to a server finishing after the app is left, on iOS and Android.
* A download going on from where it stopped, on a device and against a
  real storage service.
* `uploadInParts` against a real storage service: it is tested against a
  server on the test's own machine that speaks tus.
* A fold that runs across the screen, and a hinge with a width: tests
  only. (A fold down the screen, half open, has been seen on a foldable
  emulator: a pane on each side, a dialog on one.)
* Firefox itself, for motion that follows the scroll: what the page's
  script does there is tried in Chrome, told that it is such a browser.
* On an Android emulator, one debug run stopped answering right after a
  task ran while the app was open. It has not happened again, on the
  emulator or on a real phone. Not explained.
* Safari on a real iPhone and Firefox, for the web pages: motion that
  follows scroll, easing, dragging by touch.
* An iPad and an Android tablet; Android and macOS with a list anywhere in
  a page.
