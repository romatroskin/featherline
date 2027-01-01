# Styles: any look, in one value

A `Style` says how a box looks and how that changes with what is going on:

```dart
const pill = Style(
  fill: .primary,
  ink: .onPrimary,
  radius: 999,
  padX: .lg,
  shadow: 4,
  hovered: Style(shadow: 8),
  pressed: Style(shadow: 0, opacity: 0.9),
  disabled: Style(fill: .surface, ink: .muted),
);
```

It covers fill, a gradient, text colour, outline (all round or underneath),
corner radius, padding, shadow and opacity, each optionally different while
hovered, selected, focused, pressed, invalid or disabled. Changes between
looks are animated. Colours are the app's own (`.primary`, `.surface`,
`.danger`, `.success`, `.warning` and so on), which follow light and dark mode, or an exact one
with `Tint.color(...)`.

A style says only what it changes, so styles layer. A built-in component
has its own look; the app lays its look over that, once, in the tokens; and
one instance can differ again:

```dart
final brand = Tokens.light.copyWith(
  styles: const Styles(
    button: Style(radius: 999, uppercase: true),
    secondaryButton: Style(fill: .none, border: .border),
    input: Style(fill: .none, underline: true),
  ),
);

Button('Delete', onTap: remove, style: const Style(fill: .danger));
```

The rows, checkboxes, switches and pages of an app are restyled the same
way:

```dart
Tokens.light.copyWith(styles: const Styles(
  tile: Style(fill: .surface, radius: 14, padX: .md, selected: Style(fill: .primary)),   // rows as cards
  check: Style(radius: 12, selected: Style(fill: .danger, border: .danger)),             // ticked look
  toggle: Style(selected: Style(fill: .text)),                                           // switch when on
  page: Style(fill: .surface, padX: .lg),                                                // background, side space
))
```

For a `Check` and a `Switch`, `selected` is the look when ticked or on,
and `ink` is the colour of the tick or the knob. One `Tile`, `Check` or
`Switch` takes `style:` too.

## Shape, glass and movement

A `Style` also says how a thing is cut, what shows through it, and how
it is drawn out of place:

```dart
Style(corners: Corners.top(20))                           // a sheet: round at the top only
Style(corners: Corners(topLeft: 28, bottomRight: 28))     // any corner its own
Style(clip: true)                                         // what is inside is cut to the shape
Style(fill: Tint.color(Color(0x40FFFFFF)), blur: 10)      // frosted glass over what is behind
Style(rotate: -8)                                         // a sticker, tilted (degrees)
Style(pressed: Style(scale: 0.94))                        // shrinks under the finger
Style(hovered: Style(moveY: -2, shadow: 8))               // lifts under the pointer
Style(shadows: [Shade(2, y: 1), Shade(24, y: 12)])        // two shadows: a tight one and a soft one
Style(shadows: [Shade(4, y: 2, inner: true)])             // a shadow inside: pressed in
```

`rotate`, `scale`, `moveX` and `moveY` change how the thing is drawn and
not the room it takes, so nothing around it shifts, and they move
smoothly from one state to the next. A state says only what it changes:
a card tilted by `rotate` that has `pressed: Style(scale: 0.94)` stays
tilted while it shrinks.

`blur` shows where the fill lets it through, so give the fill a colour
that is partly clear.


## Exact measures

The steps of `Gap` keep an app even. Where a design gives numbers, a
style takes them, in logical pixels:

```dart
Style(pad: Edges(left: 12, top: 6, right: 12, bottom: 10))   // each side its own
Style(pad: Edges.symmetric(x: 20, y: 6))
Style(width: 280)                                            // an exact width
Style(maxWidth: 420)                                         // no wider than this
Style(aspect: 16 / 9)                                        // the height follows the width
Style(width: 64, aspect: 1)                                  // a square
```

## Gradient, shadow and border, in full

```dart
Style(gradient: [.primary, .surface], gradientAngle: 180)                      // top to bottom
Style(gradient: [.primary, .surface, .text], gradientStops: [0, 0.2, 1])       // where each colour sits
Style(gradient: [.primary, .surface], gradientRound: true)                     // outward from the middle
Style(shadow: 8, shadowTint: .primary, shadowY: 6)                             // a glow in the brand colour
Style(border: .border, borderEdges: Edges(top: 1, bottom: 1))                  // lines above and below only
```

`gradientAngle` counts as a stylesheet does: 0 runs up, 90 to the right,
180 down. Left out, a gradient runs from the top left corner to the
bottom right.

## Colours of your own

The theme has ten roles. A design that needs another names it once, with
its light and its dark value, and uses it wherever a `Tint` goes:

```dart
const Tint accent = Tint.pair(Color(0xFF7A3EF0), Color(0xFFC9B2FF));
const Tint raised = Tint.pair(Color(0xFFFFFFFF), Color(0xFF242833));

Box([...], style: Style(fill: raised, border: accent))
```

It follows light and dark like a role does. `Tint.color` is for a colour
that is the same in both.

## Text of your own

Four kinds of text suit most screens. A design with more names each
once, as a `TextLook`, and gives it to a `Text`:

```dart
const TextLook display = TextLook(size: 44, weight: FontWeight.w800, spacing: -1, height: 1.05);
const TextLook eyebrow = TextLook(size: 12, weight: FontWeight.w600, spacing: 1.2, uppercase: true, ink: .muted);

Text('NEW THIS WEEK', look: eyebrow)
Text('Fly further', look: display, align: TextAlign.center)
```

A look says only what differs from the text's kind: size, weight, line
height, room between letters, font, colour, italic, capitals, underline.

To change what the four kinds themselves look like, everywhere, say so
in the theme:

```dart
Tokens.light.copyWith(
  texts: const Texts(
    title: TextLook(size: 34, weight: FontWeight.w800, spacing: -0.5),
    caption: TextLook(size: 12, spacing: 0.2),
  ),
)
```

## One way of drawing

Every component draws its style the same way, so each part above means
the same on a `Box`, a `Button`, a `Tile`, a `Check` and a `Switch`.
