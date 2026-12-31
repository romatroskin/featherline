* **Rows cost less to build.** Measured on a phone, 0.6 built a frame of a
  long list about a twentieth slower than before it; this is the answer.
  * A `Row` no longer builds itself again while it is laid out to learn
    whether it has a width.
  * A look that is only padding and measures, the same in every state, is
    drawn with nothing that animates. **Changed:** such a look no longer
    eases when its padding or size changes; one with a fill, a border or a
    state still does.
  * A control's fade while held is made at its first press, not for every
    control built.
  * A `Tile` with nothing at its ends is one row instead of a row in a row.
  * The space between the children of a `Row`, a `Column` or a `Box` is the
    row's own; no widget is built for each gap.
  * A look asks the device whether it wants less motion only when it has
    something to ease.
