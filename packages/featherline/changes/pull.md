* `Pull` is a number that follows a finger between stops and settles on
  one when let go, for components that are dragged. Built on it: `Swipe`,
  a row pulled aside to show `SwipeAction`s, which a screen reader can do
  by name.
  `Pull`, `Swipe` and `SwipeAction` are new public names; an app with its
  own of the same name will be told it is defined twice, and can rename it
  or hide ours.
