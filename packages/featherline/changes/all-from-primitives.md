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
