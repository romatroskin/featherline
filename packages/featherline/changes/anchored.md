* `Anchored` floats a panel beside a control: above everything, following
  its anchor, flipping to the other side when there is no room, closing on
  a tap outside or Escape. Two components are built on it: `Tooltip`, and
  `Menu` with `MenuItem`.
  `Anchored`, `Tooltip`, `Menu` and `MenuItem` are new public names; an app with its own of the same name
  will be told it is defined twice, and can rename it or hide ours.
