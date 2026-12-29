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
