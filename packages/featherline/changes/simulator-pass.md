* A panel floated by `Anchored` is as wide as what is in it, not as wide
  as the screen.
* A `Swipe` row is cut at its own edges while it slides.
* The action button in a `Callout` shows as a button against the callout.
* A selected `Tile` is drawn a little wider than the row, so its words do
  not touch the edge of the highlight and stay in line with other rows.
* `Pressable(selected: true)` now gives its builder a `press` that is
  selected, so a style's `selected:` look applies in a component of your
  own without `press.copyWith(selected: ...)`.
