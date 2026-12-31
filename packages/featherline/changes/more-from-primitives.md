* **`Avatar`, `Spinner`, `Progress` and `Skeleton` are built from
  primitives**, each in a source file with no Flutter in it. They look and
  behave as before, with one difference: with reduced motion a `Spinner`
  now stands still.
* What they needed is part of the primitives: `Styled(center:)`,
  `Meaning(value:)`, `Pose(shiftX:, shiftY:)`, `strings` (Featherline's own
  words where a component is being built), `Image(placeholder:)` and
  `TextLook(scales:)`.
