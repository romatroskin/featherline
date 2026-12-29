# Theming and tokens

Components take every colour, space, corner and type size from one
value, `Tokens`. Change the tokens and the whole app changes; no
component is styled one at a time.

```dart
// lib/theme.dart
final lightTheme = Tokens.light.copyWith(
  primary: const Color(0xFF2F4DE0),
  radius: 8,
  fontFamily: 'Inter',
);
final darkTheme = Tokens.dark.copyWith(primary: const Color(0xFF8FA2FF));

void main() => runApp(App(home: home, light: lightTheme, dark: darkTheme));
```

`App` follows the device's light or dark setting and switches between
the two.

## A theme from one colour

`Tokens.from` works a whole theme out of a brand colour: the page, its
surfaces and borders, the texts, and the brand itself in a form that can
be read, for light or for dark.

```dart
final lightTheme = Tokens.from(const Color(0xFF7A3EF0));
final darkTheme = Tokens.from(const Color(0xFF7A3EF0), dark: true);
```

The brand keeps its hue. A brand that already reads on white is used as
it is; one that does not, such as a yellow, is darkened until it does.
Whatever the colour, every pair that text is written with passes the
contrast the check asks for. Adjust the result with `copyWith`.

[Preen](https://featherline.puffpuff.dev/preen/) shows the theme as you
pick the colour, on a sample screen in light and dark, and writes these
lines for you. It also lets you change single colours, the corners and
the spacing, and says at once when a change breaks contrast. With an app
running, the same page is the Theme tab of
[Quill](../check/quill.md), where a switch shows the theme on the app
itself as you change it.

## The tokens

| Token | What it colours or sizes | Default |
|---|---|---|
| `background` | behind everything | |
| `surface` | boxes, inputs, tiles under the pointer | |
| `text` | text | |
| `muted` | captions, hints, placeholders | |
| `primary` | the main button, links, what is chosen, the focus ring | |
| `onPrimary` | text on `primary` | |
| `danger` | errors and destructive buttons | |
| `success` | what went well: a `Badge`, `Callout` or `SwipeAction` with `tone: .success` | a green that reads on `background` |
| `warning` | what needs care: the same with `tone: .warning` | an amber that reads on `background` |
| `border` | outlines and dividers | |
| `unit` | one spacing unit in pixels | 4 |
| `radius` | corners | 12 |
| `contentWidth` | the widest a page's content gets on a wide window | 640 |
| `motion` | how long transitions take | 200 ms |
| `fontFamily` | the typeface; the device's own when not given | |
| `styles` | looks of the built-in components, below | |

Spacing is in steps of the unit: `.xs` is 1 unit, `.sm` 2, `.md` 4,
`.lg` 6, `.xl` 8. With the default unit, `.md` is 16 pixels.

Inside a component of your own, `tokens.primary` and
`tokens.size(.md)` read the values in effect.

## The look of built-in components

`styles` holds a [Style](styles-any-look-in-one-value.md) for each
built-in component, laid over its own. Give only what differs:

```dart
Tokens.light.copyWith(
  styles: const Styles(
    button: Style(radius: 999, uppercase: true),           // every button
    secondaryButton: Style(fill: .none, border: .border),  // one kind
    input: Style(radius: 4),
    tile: Style(padY: .lg),
  ),
)
```

The slots are `button`, `primaryButton`, `secondaryButton`,
`dangerButton`, `input`, `box`, `tile`, `check`, `toggle` and `page`.
One control can also be given a style directly: `Button(text, onTap:,
style: ...)`.

## The check judges a theme

Tokens are checked like screens. The check reports a `tokens` problem
when text on the background, text on the primary colour or the muted
colour falls under the contrast a person needs, and a `contrast` problem
for a control drawn too faintly, in light and in dark. A theme that
passes can be read.
