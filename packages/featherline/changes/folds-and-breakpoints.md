* **`Panes`**: two panes side by side where there is room, one on each
  side of the fold or hinge on a phone that folds, and one at a time on a
  narrow screen (`show:` says which).
* **Breakpoints of your own**: `Tokens(mediumFrom:, expandedFrom:)` say
  where an app's layouts change, instead of 600 and 840. `Adaptive`, the
  tabs and sheets go by them; `Tokens.sizeClass(width)` answers by them,
  and `SizeClass.of` takes them as arguments.
