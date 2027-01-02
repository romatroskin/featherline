# Changelog

## 0.4.8

* Screens that fold: `CheckSize.book`, `.tabletop` and `.twoScreens` (or
  `CheckSize(…, fold:, hinge:)`) check and picture a screen as it is on a
  folded phone. Needs `featherline` 0.6.13.

## 0.4.7

* **`quill carry "<name>" <dx> <dy>` and `quill let-go`**: a held drag
  that does not let go, so that `picture` and `see` show what is carried
  while it is carried. Also `carry()` and `letGo()` in the Dart and the
  browser clients. Needs featherline 0.6.5 in the app.

## 0.4.6

* `quill raise "<name>"` and `quill lower "<name>"` step a stepper or a
  slider, whose own buttons cannot be pressed by name. Needs `featherline`
  0.6.1 in the app.
* `quill swipe`, `quill hold` and `quill drag` move a finger across the
  app: a row swiped away, a long press, a row dragged to a new place.
  They need `featherline` 0.6.1 in the app.
* Quill's page says so plainly when the app has restarted or stopped since
  it connected, instead of a long failure from the old program.

## 0.4.5

* Works with Featherline 0.6.

## 0.4.4

* `quill scroll` says what went wrong in the app, where it used to say only
  that the app was too old.

## 0.4.3

* `quill scroll down`, `up`, `left` and `right` move the page, and
  `quill scroll to "<name>"` scrolls until something with that name is on
  screen. A list builds only the rows near the screen, so this is how a
  row further down is reached. The app needs `featherline` 0.5.6.
* `quill look dark`, `light` and `system` draw the app as on a phone set
  that way, for this run only, on any device and with any version of
  `featherline`.
* Both are on the page's `quill` too: `scroll(direction)`,
  `scrollTo(name)`, `look(name)`.

## 0.4.2

* `quill` takes any address `flutter run` prints, also the link to Flutter
  DevTools, so an app started with a plain `flutter run` needs no restart:
  `dart run featherline_check:quill tab --uri "<the link>"`.
* Quill's page has its commands on `quill` for a script: `see()`,
  `tap(name)`, `enter(name, text)`, `picture()`. An agent with a browser
  and no shell can drive the app by name.

## 0.4.1

* Preen shows the success and warning colours on its sample screen, in
  light and dark, lets each be changed, reports one that cannot be read,
  and writes it into the Dart (`copyWith(success: ...)`, which needs
  `featherline` 0.5.1). Shown on the running app, they are sent with the
  rest of the theme.

## 0.4.0

* `checkComponents` checks components of your own by themselves: each one
  at rest, focused, under the pointer and held down, at two widths, two
  text sizes, light and dark. `componentProblems` returns the problems of
  one case.
* A step that taps or types now scrolls its control to the middle of the
  screen. Brought only just into view, a control was cut at the edge and
  reported as a tap target that is too small.
* Works with `featherline` 0.5.

## 0.3.4

* Preen, the theme designer: a page that shows a theme made from a brand
  colour in light and dark, lets single colours, corners and spacing be
  changed, reports contrast, and writes the Dart. It is the Theme tab of
  Quill's page, where it can show the theme on the running app.

## 0.3.3

* `quill panel` opens Quill's panel inside the app.
* `quill picture` asks the app to draw its screen, which works where
  Flutter's engine cannot take a screenshot, as on the iOS simulator.
* Quill warns when files under `lib` were changed after the app last
  loaded its code, as after a hot reload that did not compile: each
  answer carries a `warning` and `changedSinceLoaded`.
* `state` finds state up to three levels inside the app's own objects,
  also in lists and maps and behind getters: `board.counts[open]`.
* Quill as a page: `quill tab` serves it for any browser, and Flutter
  DevTools shows it as the `featherline_check` tab. State by name that
  follows the app, with setting and fetching again; the calls; the screen
  as a picture and a list, with pressing and typing.

## 0.3.2

* Quill never prints a secret: state kept with `secret(...)` shows as set
  or not set, and state whose name says it is private (`token`,
  `password`, `passcode`, `secret`) has its text hidden.
* A `tap` or `enter` that finds nothing is a failure: `"ok": false`, exit
  code 1, and the commands after it in a `+` chain are not run.
* `quill picture [file]` saves a PNG of the app's screen.
* `--json` prints only the `FEATHERLINE_QUILL` lines.
* Needs Featherline 0.4.2 for the hidden secrets.

## 0.3.1

* `dart run featherline_check:quill`: Quill, the inspector. It connects to
  an app started with `flutter run` and answers, as JSON, what its state
  is by name, which server calls it made and what is on screen; it can
  press, type, set a state, fetch again and open a screen.
* It lists state declared at the top level of a file, what open screens
  keep with `keep`, and state inside an object of the app's own
  (`filters.query`). Several commands can be given at once with `+`
  between them.
* Quill needs Featherline 0.4.1 in the app.

## 0.3.0

* The rules command also finds a text written in place in `toast(...)`.
* Works with Featherline 0.4.

## 0.2.2

* Every public name now has a doc comment.

## 0.2.1

* The code is formatted with `dart format`, at the width set in the
  package's `analysis_options.yaml`. Nothing behaves differently.

## 0.2.0

First release on pub.dev.

* `dart run featherline_check:doctor` reads an app's Android and iOS files
  and says what the app uses that they do not declare: the Android version
  to compile against, the internet permission, each permission asked for,
  and what notifications need. It prints the exact lines to add.
* `dart run featherline_check:map` prints a map of an app: its screens
  with examples, its state by how long it lives, and its server calls.
* The pictures' documentation says that characters outside Roboto are drawn as boxes.
* `pictureScreens(allScreens)` saves a picture of every example of every
  screen, with a gallery page, so a screen can be looked at without a
  device.
* `dart run featherline_check:rules` reports, with file and line, where an
  app's code breaks the rules of the agent guide, and `checkRules('.')`
  does the same from a test.
* The doctor knows that an iOS app on Swift packages needs no Podfile
  switch for a permission, only its reason text.
* The survey lists `material_ui` and `cupertino_ui` among the packages that go.
* `dart run featherline_check:survey` reads an existing Flutter app and
  says what moving it to Featherline would involve: which packages go, how
  much state, networking and routing there is, and which widgets have no
  component yet.
* Renders every example of every screen at phone and tablet size, in light and dark.
* Performs walk-through steps and re-checks the screen after each.
* Reports exceptions, overflow, small tap targets, missing labels and low contrast as JSON.
* Runs every case in several languages with `locales`.
* Undoes whatever a case changes before the next one.
* Waits for fades to finish before judging a screen, so a control that has
  just become enabled is not reported as faint.
