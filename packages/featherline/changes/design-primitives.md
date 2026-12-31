* **`Layers`**: things on top of each other. The first child gives the
  size; `Layer(at:, inset:)` places another over it, and `Layer.fill`
  stretches one across it.
* **`Style` says shape, glass and movement**: `corners` (each corner's own
  radius, with `Corners.top` and the like), `clip`, `blur` (frosted glass),
  and `rotate`, `scale`, `moveX`, `moveY`, which change how a thing is
  drawn without changing the room it takes and move smoothly between
  states. Drawn by `Box`, `Button`, `Pressable` and what is built from
  them.
