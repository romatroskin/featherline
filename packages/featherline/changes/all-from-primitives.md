* **`Callout` is built from primitives.** A callout that can be closed now
  keeps the same room on both sides of its words, so they are a little
  narrower than before.
* **`Button` is built from primitives.** It looks and behaves as before.
* **`Styled` takes the theme's looks**: `base:` is a component's own look,
  `slots:` names which of the theme's `Styles` lie over it (a `StyleSlot`),
  and `style:` is the look for one use, over both. `Styled(style:)` alone
  is as before, but `style` is no longer required.
* **A `Style`'s `weight` and `uppercase` reach the `Text` inside it**, as
  its ink does. Before, only a `Button` read them.
* **`Check` and `Switch` are built from primitives.** They look and behave
  as before.
* **`Pressable(checked:)` and `Pressable(toggled:)`**: a tick box or a
  switch of your own is said as one by a screen reader, and its style's
  `selected:` look applies while it is ticked or on.
* **`Tint.ink`**: the colour of the words around, for a mark drawn beside
  them.
* A `Style`'s `shiftX` and `shiftY` now move smoothly when they change.
