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

Twins for `Page`, `Text`, `Column`, `Tile`, `Button`, `Input`, `Markdown`
and `resource.view`, `screen` and `screenOf`; `renderSite`, which starts at the home screen,
follows every tap that opens a screen, and writes each page it reaches;
and `runLive`, which makes a page live in the browser. The example is a
catalogue of three kites, fetched from a server through `api`, `shape`,
`resource` and `resources`, with a field that narrows the list as it is
typed; a form with rules that is posted to the server; and a page with a
counter. Six pages.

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
* **The browser's side is small.** 25 lines of JavaScript in the page and
  60 lines of Dart. The two compile targets behave the same, from the
  same source.
* **It is pages, not one page.** A link loads the next page, which starts
  again; a state lasts as long as its page unless it is stored.

**Data that is fetched**

* **A page is written with its data.** Writing a page reads its
  resources, which starts their fetches; the site waits for what the page
  showed as loading and writes it again, until it is whole. A title that
  comes from fetched data is the page's `<title>`.
* **The browser does not ask again.** The answers the server gave while
  a page was written go into the page, and in the browser the app's `api`
  is given them. The example's host does not exist, and its pages work:
  no request leaves the page.
* **Starting changes nothing.** The app writes the page once more before
  it takes over, and it comes out the same: in the example the document
  is not touched at all on start, and "Loading" is never shown.
* **Then it talks to its server.** Each answer a page carries is given
  once; every other request, and every later one, goes over the network
  as in the app. Nothing in Featherline had to change for that.
* **The cost is size.** With `api`, `shape`, resources and forms in use
  the example compiles to 312 KB of JavaScript, about 100 KB sent; with
  only state, it was 126 KB, 42 KB sent.

**Fields and forms**

* **A field is the browser's own,** bound to its state both ways. Typing
  sets the state; the page is written again and compared, and because the
  field already holds what the state now says, it is left alone. Typing in
  the middle of a word keeps the caret there, and the field keeps focus.
* **A form is the app's form.** `field` with its rules, `form` and its
  `action` are Featherline's core, unchanged: errors show after a field
  is left or the form is sent, nothing is posted while a rule fails, and
  Return in a field sends.

## What it has not answered

* Data that changes: a page is as fresh as its last build. Writing pages
  on a server at each request is the same code, not tried.
* `paged`, and lists that load more.
* Lists whose rows move. The difference is found by position, so a row
  put in at the top rewrites the rows under it; a field inside such a row
  would lose its place. Rows need to be matched by what they are.
* The other kinds of field: choices, dates, switches, sliders.
* Finer following. Here a change writes the whole page again and compares;
  `watch` could bound that to a part.
* That the two sides stay alike. Nothing checks that a twin takes the
  same arguments as the widget, beyond the example building both ways.
* The other fifty-odd components, themes other than the default, and the
  app's own `Tokens`.
