# Drawing

A ring that fills as work gets done, and the block for a drawing of your
own.

## Ring

```dart
Ring(roasted / total, label: 'Roasting')
Ring(0.4, label: 'Roasting', size: 96, child: Text('40%'))
Ring(null, label: 'Uploading')                 // how far is not known
```

A change eases to its new place. With no value, a part of the ring
travels round, and stands still when the device asks for reduced motion.
`thickness:` and `tint:` change its look; `child:` is shown in the middle,
shrunk to fit. Screen readers hear the label and the amount as a
percentage.

Use a ring where space is tight or the amount is the point; a
[`Progress`](motion.md) bar where there is a line of room.

## Draw: a drawing of your own

`Ring` is built on `Draw`, and so can a gauge, a spark line or a shape of
your own be. `Draw` gives you a canvas, the size of the box, and paints in
the theme's colours:

```dart
Draw(
  width: 48,
  height: 48,
  label: 'Half full',
  (Canvas canvas, Size size, Paints paints) {
    final Rect all = Offset.zero & size;
    canvas.drawOval(all, paints.fill(.surface));
    canvas.drawArc(all, -1.57, 3.14, true, paints.fill(.primary));
    canvas.drawOval(all, paints.stroke(.border, width: 2));
  },
)
```

* `paints.fill(tint)` and `paints.stroke(tint, width:)` are paints in the
  theme's colours, named as in a `Style`: `.primary`, `.surface`,
  `.border`, `.text`, `.muted`, `.danger`, `.success`, `.warning`, or `Tint.color(...)` for an
  exact one. `paints.color(tint)` is the colour itself.
* The drawing is made again when the theme changes, so it follows light
  and dark with nothing written for it.
* It never draws outside its own box.
* `label:` is what a screen reader says. Pass `null` for decoration.
* Leave out `width:` or `height:` and it takes what room there is.

`Canvas`, `Size`, `Offset`, `Rect`, `Path` and `Paint` come with
Featherline's import. To make a drawing move, put it in an
[`Animated`](motion.md) and draw with the number it gives.
