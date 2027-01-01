* **A list put in order by hand**: `ListOf(items, row, onMove: (from, to) {...})`.
  A finger held on a row picks it up, and it is dropped where it is let
  go. `to` is counted in the new order, so
  `all.insert(to, all.removeAt(from))` changes the list. A screen reader
  is offered "Move up" and "Move down" on each row; the two phrases are
  new in `FeatherlineStrings` (`moveUp`, `moveDown`), with English
  defaults and Spanish built in. Not for a list in sections.
