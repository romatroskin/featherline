* A `Page`'s side margins are part of what scrolls, so a shadow or a
  selected row's highlight that reaches into them is no longer cut off,
  and a drag that starts in the margin scrolls the page.
* A `Box` with `center: true` is as big as its content where nothing
  stretches it, as a `Button` is. Before, it filled whatever room it was
  offered, so a centred box in a wrapping row took the whole line.
* A `Menu` opened by a tap or a click no longer puts a focus ring on its
  first item; opened from the keyboard, it still does.
