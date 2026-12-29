* `Draw` is a canvas with paints in the theme's colours (`Paints`), for a
  drawing of your own that follows light and dark. Built on it: `Ring`, a
  ring that fills or goes round.
* `Canvas`, `Offset`, `Paint`, `Path`, `Radius`, `Rect`, `RRect` and
  `Size` now come with Featherline's import. A file that also imports
  them from Flutter by name may be told that import is unnecessary; remove
  it.
  `Draw`, `Paints` and `Ring` are new public names; an app with its own of
  the same name will be told it is defined twice, and can rename it or
  hide ours.
