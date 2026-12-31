* **Text of your own**: `TextLook` (size, weight, line height, room between
  letters, font, colour, italic, capitals, underline) on `Text(look:)`, and
  `Tokens.texts` to restyle the four kinds everywhere. `Text` takes
  `align:`. `FontWeight` and `TextAlign` come with Featherline's import.
* **Exact measures in a `Style`**: `pad` with `Edges` for each side,
  `width`, `height`, `minWidth`, `maxWidth` and `aspect`.
* **Gradient, shadow and border in full**: `gradientAngle`,
  `gradientStops`, `shadowTint`, `shadowX`, `shadowY`, and `borderEdges`
  for a border on some sides only.
* **Colours of your own**: `Tint.pair(light, dark)` follows light and dark
  like a role of the theme.
* **One way of drawing**: `Tile`, `Check` and `Switch` now draw their style
  as `Box` and `Button` do, so gradients, corners, blur, shadows and
  movement work on them too. A styled row's shadow is a touch darker than
  before, to match the rest.
