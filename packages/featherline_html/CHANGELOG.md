# Changelog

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