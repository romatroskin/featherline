# Changelog

## 0.1.17

* **A `Motion` that follows the scroll moves in every browser** on a live
  page. Where the browser has no scroll-driven animations, the page's
  script sets the same keyframes to where the scroll is. With no script
  it is at rest there, as before.

## 0.1.16

* **`Markdown`** follows colours and sizes among words, as the app's:
  `<font color size>`, `<big>`, `<small>`, and `color` and `font-size` in
  a `style`. Needs `featherline` 0.6.12.

## 0.1.15

* **`Markdown`**, as the app's: words set where the text says
  (`align=`, `<center>`), words in `<sup>` and `<sub>` as those tags, and
  a footnote's mark as a link to its note, each text's notes its own on
  the page.

## 0.1.14

* **`Animated.loop` goes round** on a live page, with the browser's
  frames; it stood still. The page is written again for each frame, and
  the loop stops asking for frames once nothing on the page reads it.
* **`Animated(ease:)`**, as the app's: how the number gathers and loses
  speed. Easing out unless given.
* **`Markdown(names:, numbers:)`**, as the app's: `@name` and `#123` are
  links where the app says they lead.

## 0.1.13

* **`Animated` eases.** On a live page a change of its value eases there
  over `duration` (the theme's `motion` unless given), easing out, frame
  by frame; it was shown at once. With reduced motion, and on a page with
  no script, it still is. `Animated.loop` stands still as before.
* **A `Pull` let go eases to its stop**, and so does one the app sends
  somewhere; a new drag takes it from where it is.
* **A colour read from `tokens` follows light and dark.** It is written by
  the theme's own name (`var(--primary)`), where it was the light
  theme's value.

## 0.1.12

* **`Motion` follows the scroll.** `follow: Follow.scroll(...)` and
  `Follow.entering()` are the browser's own scroll-driven animations:
  keyframes on a scroll or a view timeline, with no script. A browser
  without them shows the child at rest. `at:` writes the pose where it
  stands. The app's side of it is in `featherline` 0.6.7.

## 0.1.11

* **Saved state on a page.** What the app saves with `stored` and `secret`
  is kept by the browser (its local storage), read before the page is
  first written in the browser: a cart is there on the next visit, and a
  reader stays signed in.
* **Screens that need a sign-in.** `screen(..., requires: guard)`,
  `screenOf` and `tabs` take the guard the app's do: while it does not
  allow the screen, the guard's other screen is written in its place, at
  the same address. A guard hides; it does not protect: see the web pages
  doc. `guard`, `Guard`, `example` and `Example` are here, and `examples:`
  and `detail:` are taken, so a screen's declaration is the app's own.
* **`renderSite(also: [...])`** writes screens no link leads to when the
  site is written.
* A page the host has no file for, which the app has a screen for (an
  order just placed), is shown from within the site.
* A live page's title follows what it shows.

## 0.1.10

* **Going to another page is about twice as quick on a slow connection.**
  Beside each page of a live site there is now `page.json`: the little
  another page needs to show it (its title, what it says of itself, what
  it was written with), a few hundred bytes in place of the whole page.
  It is asked for as soon as the pointer, a finger or the keyboard is on
  a link. `serveSite` answers it too. Where there is no such file the
  page itself is asked for, as before. Measured: see "As a website" in
  the performance page.
* `dart run featherline_html:site --js ... -O4` compiles at that level in
  place of `-O2` (about a twentieth smaller; it leaves out checks, so it
  is not the default).

## 0.1.9

* **A carousel says which of its things is in sight.** `Pager(page:)` is
  written when the reader scrolls the strip, and the strip goes to the one
  the app names. `dots` shows the row of dots under it, with the one in
  sight marked.
* **Four more languages for Featherline's own words**: French, German,
  Portuguese and Italian, as in the app. The way back's name is carried by
  the page (`data-back`), in whichever language it was written.

## 0.1.8

* **`runLive(otherwise:)`**: answers what a page does not carry, in place
  of the network. For a site with nothing behind it, such as a
  demonstration: its own stand-in server goes on answering in the browser.
* `dart run featherline_html:site --js <program> <out.js> -Dname=value`
  passes what follows the file names on to the compiler, for what the app
  reads with `String.fromEnvironment`: its `base`, say.
* The Kites example is served as web pages at
  [featherline.puffpuff.dev/kites](https://featherline.puffpuff.dev/kites/),
  at an address that is not its host's root.

## 0.1.7

* **`ListOf(onMove:)` on a page**: each row has a grip at its end. It is
  dragged with the pointer, past the middle of the row before or after
  it; with the keyboard on it, the up and down arrow keys move the row
  one place. The row is the same element after a move, so the pointer
  and the keyboard stay with it.
* `FeatherlineStrings` has `moveUp` and `moveDown`, as the app's.

## 0.1.6

* **`Pull` on a page**: a number that follows the pointer's drag, mouse or
  finger, along its axis, and rests on a stop when let go: the nearest, or
  the next one the way of a flick. Across its axis the page scrolls as
  ever. `at` is written when it rests and sends it somewhere when set.
* **`Style(shadows: [...])`**: several shadows, and shadows inside the
  box, written as a stylesheet's own `box-shadow`.
* **A page in the site's language.** `SiteInfo(language: 'es')` now also
  puts the app's own `localized` texts and Featherline's words ("Try
  again", "Loading", the way back) in that language. Featherline's words
  are in English and Spanish, as in the app; in another language they are
  English. A language that runs from the right is written `dir="rtl"`.
* `FeatherlineStrings` takes what the app's does, so a set of words
  written for the app is accepted here.

## 0.1.5

* **Going from page to page of a live site loads nothing.** A link to
  another page of the site is written where the reader is: the app keeps
  what it knew (what was typed, what was fetched), and the page is there
  at once, with a short fade where the browser has one. The address, the
  title, the description, the way back, Back and Forward and where the
  reader had scrolled to are as they would be had the page been loaded.
  Every page is still a whole document for a search engine, and for a
  reader whose script has not loaded.
  A link in a new tab, to another site, or to something the app has no
  screen for is loaded by the browser, and so is any page that cannot be
  asked for.
* A screen opened from code (`orders.go()()`, `orders.open()`) goes the
  same way.

## 0.1.4

* **A site with tabs has a header in a wide window**: the site's name,
  which leads home, and the tabs' links, kept at the top as the page
  scrolls, on every page of the site and not only the tabs. The name is
  the `name:` given to `renderSite`. A page headed by that same name does
  not say it twice. On a phone nothing changes: the tabs are along the
  foot, and a page that is not a tab has its way back.
* **Fixed:** a page's description, when it is taken from the page's own
  words, no longer includes the labels of the tabs.

## 0.1.3

* **`Grid(fill: true)`**: a few children share the whole width, with no
  column left empty beside them, as in the app.
* **A screen opened from code goes there**: `orders.go()()` and
  `orders.open()` on a live page take the browser to that page, as after
  choosing in a drawer. Before, only a tap that was itself the `go` did.
* A tab's page has no way back, however it was reached, and its row of
  tabs stays at the foot of a narrow window when the page is short.
* A `Select`'s mark is drawn in from the edge, in the theme's quiet
  colour. The browser's own sat against the edge.
* A drawer is at the side on a narrow window too. Before, it was drawn as
  a sheet at the foot.

## 0.1.2

* **Choosing, as the browser's own controls**: `Select` is a `<select>`,
  `Choose` a radio group, `Segments` a row of radio buttons, `Slider` a
  range, `DateInput`, `TimeInput` and `DateTimeInput` the browser's date
  and time fields. Each is bound to its state on a live page.
* **`DataTable` is a `<table>`**: a heading puts the rows in order, and
  again the other way round; a row with `onTap` is a link.
* **`tabs` and `tab`**: each tab is a page of its own, and every one
  carries the row of links to the others, along the foot of a narrow
  window and the top of a wide one. A site is found from its tabs.
* **`drawer`**: a sheet at the side.
* **`ListOf`** with its sections, header and footer; **`Pager`** as a strip
  that scrolls sideways and stops at each thing, with no script;
  **`Swipe`**, whose actions are under a mark at the row's end;
  **`DateRangeInput`** as two date fields; **`Watch`** and **`Unfold`**.

## 0.1.1

* `Ring` and `Stepper` are on a page, from the app's own source.
  `Styled(fit:)` and `Meaning(onRaise:, onLower:)` have twins: a number to
  step takes the arrow keys.
* `Anchored`, `Menu` and `Tooltip` are on a page. A tooltip shows by the
  stylesheet alone, so it works with no script; a menu opens beside its
  button, turns to the other side where there is no room, closes on a
  press outside or Escape, and takes the arrow keys.
* `sheet` and `close` on a live page: the sheet is the browser's dialog, at
  the foot of a narrow window and in the middle of a wide one.
* `Style(gradientRound:)` is a round gradient on a page too.
* Under a look's ink, captions take the ink too, as in the app. Before, a
  caption in a filled, selected chip kept its quiet colour.

## 0.1.0

A preview: the first version.

* Writes an app's Featherline screens out as plain HTML pages, from the
  screens' own code: `renderSite` for a site of files, `serveSite` for a
  server that writes each page when it is asked for.
* `runLive` makes a page live in the browser: taps, text fields, switches
  and whatever reads a state, compiled to JavaScript or WebAssembly.
* Twins for `Page`, `Text`, `Column`, `Tile`, `Button`, `Input`, `Switch`,
  `Check`, `Markdown`, `resource.view`, `paged.list`, `screen` and
  `screenOf`, and for the theme: `Tokens`, `Styles`, `Style`, `Tint`,
  `Color`.

* Twins for `Row`, `Grid`, `Box`, `Image`, `Adaptive`, `Badge`, `Callout`,
  `Avatar`, `Message`, `Spinner`, `Progress` and `Accordion`, and for the
  layout names `Expanded`, `Spacer` and `SizedBox`.
* Twins for `Layers` and `Layer`, and for what `Style` says of shape, glass
  and movement: `corners`, `clip`, `blur`, `rotate`, `scale`, `moveX`,
  `moveY`.
* Twins for `TextLook`, `Texts`, `Edges`, `Tint.pair`, and the rest of what a
  `Style` says: exact measures, gradient angle and stops, shadow colour and
  offset, a border on some sides.
* Twins for `Motion`, `Pose` and `Ease` (keyframes the browser runs, with no
  script) and for `Text.rich` and `Span`.
* What a site says of itself: `SiteInfo` gives each page a description, its
  address, a share picture and its fonts, and the site a `sitemap.xml` and
  `robots.txt`.
* `confirm`, `alert` and `toast` on a live page; `keep` and `tokens` in a
  component; twins for `Scroll` and `Icon`.
* A twin for `Panes`; `Adaptive` and `Panes` change layout at the widths the
  theme gives.
* `Draw` is written as SVG by the app's own painting code, with twins for
  `Canvas`, `Paints`, `Path` and the geometry. `Animated` shows its value.
* A component of the app's own (`Component`, with `Pressable` and
  `Box(press:)`) is a part of the page with nothing done for it.