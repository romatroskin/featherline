# Swipe and drag

A row that is pulled aside to show things to do with it, and the block it
is made of.

## Swipe

```dart
Swipe(
  end: [
    SwipeAction('Archive', onTap: () => archive(order)),
    SwipeAction('Delete', tone: .danger, onTap: () => delete(order)),
  ],
  start: [SwipeAction('Pin', tone: .neutral, onTap: () => pin(order))],
  child: Tile(order.title, subtitle: order.detail, onTap: order.open),
)
```

`end:` is behind the side where a line of text ends, shown by pulling the
row toward where it starts; `start:` is behind the other side. In a
language read right to left the sides swap by themselves.

* The row stays open when pulled far enough or flicked.
* It closes when an action is chosen, when the row is tapped, and when
  another row is opened.
* Closed, the row works as usual: its own tap still opens it.
* `tone: .danger` is for an action that destroys something; `.success`
  and `.warning` are there too, as for a badge.

A screen reader offers the same actions on the row itself, by name, with
no pulling. The keyboard cannot pull, so on a screen that is used with one
give the actions another way as well, such as a
[`Menu`](tooltips-and-menus.md) at the end of the row.

Ask before destroying: an action runs at once, so one that cannot be
undone should `confirm` first or leave a `toast` with Undo.

## Pull: dragging in a component of your own

`Swipe` is built on `Pull`, and so can a bottom panel, a card that is
flicked away or a control of your own be. `Pull` is a number that follows
a finger:

```dart
Pull(
  axis: Axis.horizontal,
  stops: const [-160, 0],
  builder: (double pulled) => fl.Transform.translate(offset: fl.Offset(pulled, 0), child: card),
)
```

(`fl.` is raw Flutter, `import 'package:flutter/widgets.dart' as fl;`, for
the part that moves the card.)

* The number, in logical pixels, moves with the finger between the
  smallest and the largest of `stops`.
* Let go, it settles on the nearest stop; a flick carries it on to the
  next one that way.
* `at:` is a state holding the stop it rests on. Read it to know where it
  is; set it to send it there: `drawer.set(0)`.
* Settling takes the theme's timing, and no time when the device asks for
  reduced motion.
* `axis: Axis.vertical` for up and down; `enabled: false` to hold it
  still.

A drag cannot be done from a keyboard or by a screen reader. A component
built on `Pull` has to give another way to do the same thing, as `Swipe`
does.
