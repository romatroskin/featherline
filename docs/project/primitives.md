# Primitives, and what is built from them

Featherline is moving to a small set of **primitives**, with every other
component built from them, in one source file that serves every
platform. This page says where that stands.

## Why

* A design of your own is possible exactly when the primitives can say
  it. If Featherline's own components are built from them, they can.
* One source cannot drift. Where an app is written out as web pages
  (`featherline_html`), a component built from primitives is compiled
  against the HTML primitives, with nothing written twice.

## The primitives

These are written for each platform, by hand.

| Kind | Primitives |
|---|---|
| Layout | `Page`, `Column`, `Row`, `Grid`, `Box`, `Styled`, `Layers`, `Adaptive`, `Scroll` |
| Content | `Text`, `Image`, `Icon`, `Draw`, `Markdown` |
| Look and movement | `Style`, `TextLook`, `Tint`, `Motion`, `Animated`, `Unfold` |
| Touch and typing | `Pressable`, `Input`, `Swipe`, `Pull`, `Anchored` |
| Meaning | `Meaning` (what a screen reader says) |
| Your own | `Component` |

## Built from primitives

| Component | State |
|---|---|
| `Badge`, `Avatar`, `Spinner`, `Progress`, `Skeleton`, `Callout`, `Button`, `Check`, `Switch`, `Tile`, `Message`, `Ring`, `Stepper`, `Menu`, `Tooltip` | built from primitives, one source |
| `Accordion`, `Select`, `Choose`, `Segments`, `Slider`, `DateInput`, `TimeInput`, `DateTimeInput`, `DateRangeInput`, `DataTable`, `ListOf`, `Pager`, `Swipe`, `tabs` | written for each side, and meant to stay so: in the app each is Featherline's own, drawn and behaving the same on every phone; on a page each is the browser's own element (`<details>`, `<select>`, radio buttons, a range, date and time fields, `<table>`, links), which a reader, a keyboard and a screen reader already know |

**Where the line is.** A component is built once from primitives when it
is a look and a behaviour of Featherline's own: a button, a row, a badge,
a menu. It is written for each side when the web already has an element
that does the job better than anything drawn could: a date field with the
browser's calendar, a table a screen reader reads by row and column. A
component of your own is the first kind, and has every primitive the
built-in ones have.

## What the audit found

Before this work, nearly every component was written with raw Flutter
widgets. The reasons were few, and each is now a part of a primitive:

| Why a component left the primitives | Answer |
|---|---|
| Saying what a part is to a screen reader | `Meaning` |
| Padding, sizes, staying as small as its content | `Style` (`pad`, `width`, `minWidth`, `hug`) |
| A look with none of the theme's box in it | `Styled` |
| Things on top of each other, one hanging over a corner | `Layers`, with `Style(shiftX:, shiftY:)` |
| Small drawn marks | `Draw` |
| Fades, slides, a change with a state | `Style` states and `Motion` |
| A part in the middle of a row that stretches | `Styled(center: true)` |
| A share of a width | a `Row` of `Expanded` parts |
| Something that travels across | `Motion` with `Pose(shiftX:)` |
| An amount said aloud | `Meaning(value:)` |
| Featherline's own words, in the app's language | `strings` |
| The app's theme restyling a component | `Styled(base:, slots:, style:)`: the component's own look, then the theme's for each `StyleSlot`, then the one for this use |
| A look drawn wider than its content, so a selected row's words do not move | `Style(bleed:)` |
| A look with nothing to draw adding nothing to the tree | `Styled` and `Box` draw only what a look asks |
| A row that is the chosen one, said as that | `Meaning(selected:)` |
| Something ticked or switched, said as that | `Pressable(checked:)`, `Pressable(toggled:)` |
| A mark in the colour of the words around it | `Tint.ink` |
| A knob that slides | `Style(shiftX:)`, which now moves smoothly |
| Words taking their weight and capitals from the style around them | a `Style`'s `weight` and `uppercase` reach the `Text` inside |
| A picture laid over something that should show through | `Image(placeholder: false)` |
| Letters that do not grow with the device's text size | `TextLook(scales: false)` |

## Rules for a component built from primitives

* Its file imports `package:featherline/featherline.dart` and nothing
  else. No Flutter.
* It is a `Component`.
* It keeps its name, its arguments and its tests.
