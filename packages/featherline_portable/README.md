# featherline_portable

An experiment, not a package to use yet.

**The question:** can a screen be written once, in Featherline's own
components, and be an app screen drawn by Flutter and also a page of
plain HTML on the web, readable by a search engine and light to load?

**How it is tried:** `package:featherline_portable/portable.dart` gives
the same names in two forms. In a Flutter app they are Featherline's
widgets. In a plain Dart program, which has no `dart:ui`, they are HTML
twins that take the same arguments and write text. A screen that imports
only that library does not know which it got.

```dart
import 'package:featherline_portable/portable.dart';

final Screen0 home = screen('/', () => Page(title: 'Kites', [
  for (final kite in kites) Tile(kite.name, subtitle: kite.line, onTap: kiteScreen.go(kite.id)),
]));
```

```sh
dart run example/tool/site.dart      # writes build/site: one index.html a page
flutter test                          # the same screens, as an app
```

## What is in it

Twins for `Page`, `Text`, `Column`, `Tile`, `Button` and `Markdown`,
`screen` and `screenOf`, and `renderSite`, which starts at the home
screen, follows every tap that opens a screen, and writes each page it
reaches.

## What it found

* A twin is small: `Text` is 15 lines, `Tile` 25, the stylesheet for all
  six 35. `Markdown` is the largest at about 100, because it writes every
  block the reader knows; it reuses the reader itself.
* A tap is a closure, which cannot be read, but it can be recognised.
  `kiteScreen.go(id)` makes the tap, in Featherline and here; the HTML
  side remembers which address each one it made leads to, and a component
  given one writes a link. Any other tap is marked as needing the app's
  code and is never run, so writing the site has no side effects. The
  screens' code is exactly what it is in an app.
* Screens that refer to each other need their types written
  (`final Screen0 home = ...`). That is Dart, on both sides.

## What it has not answered

* Taps that do something (a counter, a form): they need Dart running in
  the browser and a way to update the page. The plan is a small script
  that connects Featherline's state to the elements that read it.
* Data that is fetched: `resource` and `paged` have to be waited for
  before a page is written.
* That the two sides stay alike. Nothing checks yet that a twin takes the
  same arguments as the widget, beyond the example compiling both ways.
* The other fifty-odd components, and themes other than the default.
