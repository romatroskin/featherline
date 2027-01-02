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
* A task scheduled with `featherline_background` running on a real iPhone
  (a simulator schedules nothing), with `every` and with `soon`.
* A call to a server finishing after the app is left, on iOS and Android.
* A download going on from where it stopped, on a device and against a
  real storage service.
* `uploadInParts` against a real storage service: it is tested against a
  server on the test's own machine that speaks tus.
* A fold on an emulator or a device: folds are played by tests, the
  check and Plume.
* Firefox itself, for motion that follows the scroll: what the page's
  script does there is tried in Chrome, told that it is such a browser.
* On Android, one debug run stopped answering right after a task ran while
  the app was open; later runs, debug and release, did not. Not explained.
* Safari on a real iPhone and Firefox, for the web pages: motion that
  follows scroll, easing, dragging by touch.
* An iPad and an Android tablet; Android and macOS with a list anywhere in
  a page.
