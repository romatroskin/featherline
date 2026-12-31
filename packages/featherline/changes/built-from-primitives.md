* **`Styled`**: a child drawn with a `Style` and nothing of the theme's.
* **`Meaning`**: what a screen reader says of a part of your own
  component: a label in place of what is inside, a picture, something
  said when it changes, or decoration left unsaid.
* **`Style`** gains `hug` (as small as what is inside, where a parent
  would stretch it) and `shiftX`, `shiftY` (drawn out of place by a share
  of its own size, toward the end of a line).
* **`Place`** gains the corners and edges that follow the way lines run:
  `topStart`, `topEnd`, `start`, `end`, `bottomStart`, `bottomEnd`.
  `Place.alignment` is now an `AlignmentGeometry`.
* **`Badge` is built from these**, in a source file with no Flutter in
  it. It looks and behaves as before.
