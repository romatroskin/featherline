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

## What has no page yet

* `Pull` and dragging to reorder. A carousel does not say which of its
  things is in sight.
* A drawing that moves every frame; `Animated` shows its value at once.
* Moving between screens without loading a page.
* Featherline's own words in languages other than English.
* A fold: `Panes` goes by width.
* `tokens` gives the light theme, so its colours are right in light only;
  a `Tint` follows both.

See `examples/kites` for an app that is also a website, with a test that
uses the written site in a real browser.
