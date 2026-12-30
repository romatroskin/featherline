# featherline_html

An experiment, not a package to use yet.

**The question:** can a screen made of Featherline's components be an app
screen drawn by Flutter and also a page of plain HTML on the web,
readable by a search engine and light to load, from the same code?

**How it is tried.** The screens are ordinary Featherline code and import
`package:featherline/featherline.dart` as any app does. This package has
*twins* of the components: the same names, taking the same arguments,
that write HTML text. To build the site, a program is run with the name
`featherline` meaning the twins:

```sh
dart run featherline_html:site example/tool/site.dart   # writes build/site
flutter test                                             # the same screens, as an app
```

Nothing in the project changes for that: the runner writes a second
package map under `.dart_tool` and runs the program with it. The editor,
the analyzer and the app go on seeing Featherline itself.

```dart
import 'package:featherline/featherline.dart';

final Screen0 home = screen('/', () => Page(title: 'Kites', [
  for (final kite in kites) Tile(kite.name, subtitle: kite.line, onTap: kiteScreen.go(kite.id)),
]));
```

## What is in it

Twins for `Page`, `Text`, `Column`, `Tile`, `Button` and `Markdown`,
`screen` and `screenOf`, and `renderSite`, which starts at the home
screen, follows every tap that opens a screen, and writes each page it
reaches. The example is a catalogue of three kites: five pages.

## What it found

* **The screens need no change at all,** not even their import. A first
  try had them import a library that picked a side by what the program
  was built for; the analyzer then showed the HTML side inside the
  Flutter app. Swapping what the package name means, only for the site
  build, has no such cost.
* **A screen that cannot be a page says so when the site is built.** It
  uses a name the twins do not have, so the build stops at that name.
* **A twin is small:** `Text` is 15 lines, `Tile` 25, the stylesheet for
  all six 40. `Markdown` is about 100, because it writes every block the
  reader knows; the reader itself is Featherline's, reused.
* **A tap cannot be read, but it can be recognised.** `kiteScreen.go(id)`
  makes the tap, in Featherline and here; the twins remember which
  address each one leads to, and a component given one writes a link.
  Any other tap is marked as needing the app's code and is never run, so
  writing the site has no side effects.

## What it has not answered

* Taps that do something (a counter, a form): they need Dart running in
  the browser and a way to update the page. The plan is a small script
  that connects Featherline's state to the elements that read it.
* Data that is fetched: `resource` and `paged` have to be waited for
  before a page is written.
* That the two sides stay alike. Nothing checks that a twin takes the
  same arguments as the widget, beyond the example building both ways.
* The other fifty-odd components, themes other than the default, and the
  app's own `Tokens`.
