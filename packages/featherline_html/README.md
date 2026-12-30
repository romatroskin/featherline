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
`screen` and `screenOf`; `renderSite`, which starts at the home screen,
follows every tap that opens a screen, and writes each page it reaches;
and `runLive`, which makes a page live in the browser. The example is a
catalogue of three kites and a page with a counter: five pages.

```sh
dart run featherline_html:site example/tool/site.dart build/site            # the pages
dart run featherline_html:site --js example/web/main.dart build/site/app.js  # the app, for the browser
```

`--wasm ... build/site/app.wasm` with `site.dart build/site --wasm`
compiles and loads it as WebAssembly instead; `site.dart --static` writes
pages with no script at all.

## What it found

**Writing the pages**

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
  Any other tap is code, and is never run while the site is written.

**Making them live**

* **The same code runs in the browser.** The screens and the twins are
  compiled for it, and the page is written again there inside one of
  Featherline's own `effect`s: every state read while writing is followed,
  and when one changes the page is written again and only the difference
  is put into the document. In the example a tap on the counter makes two
  changes to the page: the words, and the button that became enabled.
* **The whole of it is small.** The browser's side is 25 lines of
  JavaScript in the page and 50 lines of Dart. Compiled, the example with
  all of Featherline's core is 126 KB of JavaScript (42 KB sent), or
  114 KB as WebAssembly with its loader (43 KB sent). The two behave the
  same, from the same source.
* **It is pages, not one page.** A link loads the next page, which starts
  again; a state lasts as long as its page unless it is stored.

## What it has not answered

* Data that is fetched: `resource` and `paged` have to be waited for
  before a page is written, and handed to the browser so it does not
  fetch again.
* Text fields and forms. The way the difference is put in place keeps
  elements that stay, which is what a field's caret needs, but no field
  has been tried.
* Finer following. Here a change writes the whole page again and compares;
  `watch` could bound that to a part.
* That the two sides stay alike. Nothing checks that a twin takes the
  same arguments as the widget, beyond the example building both ways.
* The other fifty-odd components, themes other than the default, and the
  app's own `Tokens`.
