# featherline_html

**A preview.** Writes an app's [Featherline](https://featherline.puffpuff.dev)
screens out as plain HTML pages: readable by a search engine, light to
load, and live in the browser. The screens are the app's own code,
unchanged.

It covers a part of Featherline today, listed below, and what it offers
may change.

```sh
flutter pub add featherline_html
```

```dart
// lib/screens.dart: an ordinary Featherline screen.
import 'package:featherline/featherline.dart';

final Screen0 home = screen('/', () => Page(title: 'Kites', [
  Input(filter, label: 'Find a kite'),
  kites.view((all) => Column([
    for (final kite in all.where(matches)) Tile(kite.name, subtitle: kite.line, onTap: kiteScreen.go(kite.id)),
  ])),
]));
```

In the app, Flutter draws it. For the web:

```dart
// tool/site.dart
import 'package:featherline_html/site.dart';

Future<void> main() async {
  shop.use(recorded(overNetwork));               // fetch as usual, and keep the answers
  final site = await renderSite(home, name: 'Kites', script: '/app.js', light: lightTheme, dark: darkTheme);
  for (final page in site.entries) { /* write page.value to page.key/index.html */ }
}
```

```sh
dart run featherline_html:site tool/site.dart                          # the pages
dart run featherline_html:site --js web/main.dart build/site/app.js     # the app, for the browser
```

## How it works

This package has **twins** of Featherline's components: the same names,
taking the same arguments, that write HTML where the widgets draw.
`featherline_html:site` runs or compiles a program with the name
`package:featherline` meaning the twins. Nothing in the project changes
for that: a second package map is written under `.dart_tool`, and the
editor, the analyzer and the app go on seeing Featherline itself.

* **A page is written with its data.** Reading a `resource` starts its
  fetch; the page is written again once what it showed as loading has
  come. A title that is fetched is the page's `<title>`.
* **A tap that opens a screen is a link.** `kiteScreen.go(id)` makes the
  tap, and the twins remember where each one leads. Every screen reached
  that way from the home screen is a page.
* **A page carries what it was written from.** The server's answers go
  into the page, so in the browser nothing is fetched twice and nothing
  changes when the app takes over. After that it talks to its server.
* **A live page is the same code.** The screens are compiled for the
  browser, and the page is written again there inside one of Featherline's
  own `effect`s: when a state it read changes, it is written again and
  only the difference is put into the document. A field keeps its caret,
  and a row that stays is the same element.
* **The theme is the app's.** `Tokens` become CSS variables, light and
  dark; `Styles` and a `style:` become rules, and their states (`hovered`,
  `focused`, `pressed`, `disabled`, `invalid`, `selected`) the selectors a
  browser already has.
* **A screen that cannot be a page says so when the site is built:** it
  uses a name the twins do not have, and the build stops at that name.

## What has a twin

| | |
|---|---|
| Layout and text | `Page`, `Column`, `Row`, `Grid`, `Box`, `Adaptive`, `Panes`, `Layers`, `Layer`, `Motion`, `Expanded`, `Spacer`, `SizedBox`, `Text` and `Text.rich`, `Markdown`, `Image` |
| Rows and actions | `Accordion` |
| Drawing | `Draw` with `Canvas`, `Paints`, `Path`, `Rect`, `RRect`, `Offset`, `Size`; `Animated` and `Animated.loop` (they move on a live page) |
| Labels and reports | `Message` |
| Input | `Input` with `field` and `form` |
| Data | `resource.view`, `paged.list` (with "Show more") |
| Your own | `Component` (with `keep` and `tokens`), `Pressable`, `Box(press:)`, `Styled`, `Meaning` |
| Scrolling and icons | `Scroll`, `Icon` with `IconData` (name the font in `SiteInfo.fonts`) |
| Choosing | `Select`, `Choose`, `Segments`, `Slider`, `DateInput`, `TimeInput`, `DateTimeInput`, `DateRangeInput`: the browser's own controls |
| Lists, tables and tabs | `ListOf`, `DataTable` (a `<table>`), `tabs` and `tab` (pages that link to each other) |
| Swiping | `Pager` (a strip that stops at each thing), `Swipe` (its actions under a mark at the row's end) |
| Floating | `Anchored`, `Menu`, `Tooltip` |
| Asking and telling | `confirm`, `alert`, `toast`, `sheet`, `drawer` and `close` on a live page |
| From Featherline's own source | `Badge`, `Avatar`, `Spinner`, `Progress`, `Skeleton`, `Callout`, `Button`, `Check`, `Switch`, `Tile` (built from the primitives; nothing written for the web) |
| Screens | `screen`, `screenOf` |
| Theme | `Tokens` (and `Tokens.from`), `Styles`, `Style` (with `Corners`, blur, clip, rotate, scale and move), `Tint`, `Color` |

Everything in Featherline's core works as it is, because it is the core
itself: `state`, `computed`, `effect`, `api`, `shape`, `resource`,
`resources`, `paged`, `field`, `form` and their rules.

`dart run tool/in_step.dart` compares each twin's arguments with its
widget's, and fails when a twin takes something its widget does not.

## Components of your own

A component an app writes for itself, as a `Component` built from
Featherline's own, needs nothing done for the web: the same class is a
widget in the app and a part of the page.

```dart
class Chip extends Component {
  const Chip(this.label, {required this.onTap, this.chosen = false});
  final String label;
  final VoidCallback? onTap;
  final bool chosen;

  @override
  Widget build() => Pressable(
    label: label,
    selected: chosen,
    onTap: onTap,
    builder: (context, press) => Box(
      press: press,
      style: const Style(radius: 999, border: .border, selected: Style(fill: .primary, ink: .onPrimary)),
      [Text(label, kind: .caption)],
    ),
  );
}
```

`Pressable` becomes a button (or a link, when its tap is a screen's
`go`), and the box inside follows that element's hover, press, focus
and chosen state through the stylesheet.

A component's `keep` (state of its own) and `tokens` work on a page as in
the app.

## Drawings

A `Draw` runs the app's own painting code against a canvas that writes
SVG. The drawing is in the page as shapes: there with no script, sharp
at any size, and in the theme's colours by the stylesheet alone, so it
follows light and dark with nothing redrawn. When a state it reads
changes, the page is written again and the shapes are patched.

Why SVG and not a `<canvas>`: one frame of a drawing with moving parts
was timed three ways in Chrome (rewriting the SVG, patching the SVG's
attributes, and replaying on a canvas). Up to about 200 shapes all three
kept every frame; script time was 0.9, 0.5 and 0.1 ms. At 1,000 shapes
rewriting SVG began to drop frames (3.8 ms of script and slower layout)
while patching and canvas held. So SVG is right for what a page shows
and for a drawing that changes with state, and a drawing redrawn every
frame with hundreds of shapes wants a canvas, which is not here yet.
(One machine, Chrome without a graphics card: a guide, not a benchmark.)

## What is not here yet

* **`Mark`** has no twin yet.
* **`confirm`, `alert`, `toast`, `sheet` and `drawer` need a live page.**
  On a page with no script nobody is asked and nothing opens.
* A `Select`'s `search` does nothing: a browser's select finds an option
  as its name is typed.
* **A colour's number from `tokens` is the light theme's.** The colour
  itself is written by its name and follows light and dark; code that
  reckons with `Color.value` gets the light one.
* **A number that moves writes the page again each frame.** `Animated`
  and `Animated.loop` move on a live page; with no script they stand
  still. `Motion` is the browser's own and costs nothing.
* **A drawing with no size** is made for 320 by 160 and scaled to fit.
* **`Adaptive` writes every layout it is given**, and the browser shows
  the one that fits, so what is in two layouts is in the page twice.
* **A server for many people at once.** `serveSite` writes one page at a
  time, because an app's state is one for the whole program.
* **With no script, a link loads a page**, and a state lasts as long as
  its page unless it is stored. On a live site a link does not load: the
  app writes the next page where the reader is and keeps what it knew.
* **A small script.** The example's is 470 KB, 149 KB sent, with nothing
  yet done to make it smaller.
* **Featherline's own tools.** Quill, Plume and a screen's examples do not
  know about pages.

## The example

[`examples/kites`](../../examples/kites) is one set of screens run both
ways: a list fetched from a server and narrowed by a field and a switch,
a page for each kite, a form that is posted, a list that comes three at a
time, a counter, and a theme made from one brand colour.
