# Your own components

A component is a class with one method:

```dart
class Chip extends Component {
  const Chip(this.label, {super.key, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build() => Pressable(
    label: label,
    onTap: onTap,
    builder: (context, press) => Box(
      press: press,
      center: true,
      style: const Style(radius: 999, hovered: Style(fill: .primary, ink: .onPrimary)),
      [Text(label, kind: .caption)],
    ),
  );
}
```

* `Component` is a Flutter widget underneath. It rebuilds on its own,
  without its parent; it can be `const` and take a `key`; it shows under
  its own name in the inspector; and an edit to `build` appears on hot
  reload. `build` takes no context, and state it reads is tracked.
* `Pressable` gives a touch target of at least 48 by 48, the hand cursor,
  Enter and Space to activate, a dimmed look while pressed or disabled, and
  with `label:` an announcement as a button. It tells the builder what is
  going on (`press`).
* `Box` draws a `Style` and lays its children out in a column.
  `center: true` puts them in its middle, which a small control needs:
  `Pressable` makes it at least 48 tall, and its words would otherwise sit
  at the top. A centred box is still only as big as its content unless
  something stretches it.
* `Pressable(selected: chosen, ...)` tells screen readers the control is
  selected and gives `press` the same, so the style's `selected:` look
  applies.
* `Anchored` floats a panel beside a control: see
  [Tooltips and menus](tooltips-and-menus.md).
* `Animated` is a number that eases to where it should be, for a
  component that moves: see [Motion](motion.md).
* `Pull` is a number that follows a finger, for a component that is
  dragged: see [Swipe and drag](swipe-and-drag.md).
* `Draw` is a canvas with paints in the theme's colours: see
  [Drawing](drawing.md).
* `tokens` gives the design tokens while building: `tokens.size(.md)`,
  `tokens.primary`, `tokens.textStyle(.body)`.

Five more, each from one or two of these parts, are in the
[cookbook](cookbook.md).

A component built this way follows the theme and dark mode, and the check
tool judges it like a built-in one. `checkComponents` checks it by itself,
in every state, width, text size and theme; see
[Checking a component of your own](../../packages/featherline_check/README.md).
To look at those states yourself, side by side in light and dark, give the
same components to `PlumeStates`; see
[Plume, the gallery](../../packages/featherline_plume/README.md). A small piece with no state of its own
can also be a plain function that returns a widget.
