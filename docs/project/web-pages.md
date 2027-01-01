# An app as web pages

`featherline_html` writes a Featherline app out as plain HTML: pages a
search engine reads, that show with no script, and that come alive in the
browser when the app's own code is loaded. It is a **preview**: it covers a
part of Featherline, and what it offers may change.

```sh
flutter pub add featherline_html
```

The app's code does not change. A screen is written by the same code that
builds it in the app, against HTML versions of Featherline's primitives;
components built from primitives, Featherline's and the app's own, are
compiled from their one source.

## Writing a site

```dart
// tool/site.dart
import 'package:featherline_html/site.dart';
import 'package:shop/screens.dart';
import 'package:shop/theme.dart';

Future<void> main(List<String> arguments) async {
  final Site site = await renderSite(
    home,
    name: 'Kite shop',
    script: '/app.js',                    // leave out for pages with no script
    light: lightTheme,
    dark: darkTheme,
    info: const SiteInfo(
      url: 'https://kites.example',
      description: 'Kites for light wind, made to order.',
      image: '/share.png',
      descriptions: {'/about': 'Who makes the kites, and how.'},
      fonts: [SiteFont('Inter', '/fonts/inter.woff2', weight: '100 900')],
    ),
  );
  // An address that ends in a file's name (/sitemap.xml) is a file;
  // any other is a page, written as <address>/index.html.
}
```

```sh
dart run featherline_html:site tool/site.dart build/site
dart run featherline_html:site --js web/main.dart build/site/app.js
```

`renderSite` starts at the home screen and follows every tap that opens a
screen. A page waits for what it fetches, so it is written with its data,
and carries the answers it stands on so the browser does not ask again.

## What a site says of itself

With `SiteInfo`, each page has a description (its own from
`descriptions`, or the site's, or its first words), its address, a title
and picture for a link shown as a card, and the fonts it uses. With a
`url`, the site gains `sitemap.xml` and `robots.txt`.

## Live pages

`web/main.dart` names the app's screens and calls `runLive`. From then on
the page is written again whenever a state it read changes, and the
difference is put in place: taps, typing, forms, lists that load more,
`confirm`, `alert`, `toast` and `sheet`, and what a component keeps with
`keep`.

A site that is not at the root of its host gives the same `base` to
`renderSite` and to `runLive`. A site with no server behind it gives
`runLive` an `otherwise`: what answers a request the page does not carry,
in place of the network. The Kites example is served that way at
[featherline.puffpuff.dev/kites](https://featherline.puffpuff.dev/kites/).

### From page to page

On a live site a link to another of its pages does not load it. The page is
asked for as a browser would ask, what it was written with is handed to the
app, and the app writes the page where the reader is. So the app keeps what
it knew: what was typed on one page is there on coming back to it, and what
was fetched is not fetched again.

What is asked for is `page.json`, written beside each page of a live
site: its title, what it says of itself and what it was written with, in
a few hundred bytes. It is asked for as soon as the pointer, a finger or
the keyboard is on the link, so it is often there by the press. A host
that has no such file is asked for the page itself, which says the same.

The address, the title, the way back, Back and Forward and where the reader
had scrolled to are what they would be had the page been loaded. A link
opened in a new tab, a link to another site and a link to something the app
has no screen for are the browser's, as ever; so is every link when the
script has not loaded, or when asking for the page fails.

## What each thing is on a page

Components built from Featherline's primitives are compiled from their
one source. The rest are the browser's own elements:

| Featherline | On a page |
|---|---|
| `Select` | `<select>` |
| `Choose` | a radio group |
| `Segments` | a row of radio buttons |
| `Slider` | a range, its value shown beside its name |
| `DateInput`, `TimeInput`, `DateTimeInput`, `DateRangeInput` | the browser's date and time fields |
| `DataTable` | `<table>`; a heading puts the rows in order |
| `Accordion` | `<details>`, which opens with no script |
| `tabs` | each tab is a page, and every one links to the others: along the foot on a phone; in a wide window, a header with the site's name on every page |
| `ListOf` | a column, with its sections; with `onMove`, a grip on each row, for the pointer and the arrow keys |
| `Pager` | a strip that scrolls sideways and stops at each thing; `page` says which is in sight and sends it to one; dots under it |
| `Swipe` | the row, with its actions under a mark at its end |
| `Menu`, `Tooltip`, `Anchored` | a panel beside its anchor; a tooltip needs no script |
| `sheet`, `drawer`, `confirm`, `alert` | the browser's `<dialog>` |
| `Draw` | SVG |

## What has no page yet

* A drawing that moves every frame; `Animated` shows its value at once.
  `Pull` follows the pointer, and goes to its stop at once, with no easing.
* Featherline's own words in a language the app has no words for: they are
  English. (English, Spanish, French, German, Portuguese and Italian are
  built in, as in the app.)
* A fold: `Panes` goes by width.
* `tokens` gives the light theme, so its colours are right in light only;
  a `Tint` follows both.

See `examples/kites` for an app that is also a website, with a test that
uses the written site in a real browser.
