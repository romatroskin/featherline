# Tooltips and menus

Two things that float next to a control, and the block they are made of.

## Tooltip

A few words that appear beside a control: under the pointer after a
moment, when the control is focused from the keyboard, and on a long press.

```dart
Tooltip('Share the roast log', child: shareButton)
Tooltip('Opens in the browser', side: .below, child: link)
```

A screen reader is given the words as the control's hint. Keep to what
helps: a tooltip cannot be reached by a tap, so what the user must know
belongs on the screen.

## Menu

A button that opens a short list of things to do, next to itself.

```dart
Menu('More', items: [
  MenuItem('Rename', onTap: rename),
  MenuItem('Duplicate', onTap: duplicate),
  MenuItem('Delete', danger: true, onTap: delete),
  MenuItem('Archive', onTap: null),          // switched off
])
```

The list closes when an item is chosen, on a tap outside, and on Escape.
From the keyboard, Enter opens it, the arrow keys move through the items
and Enter chooses one. Every row is a full touch target.

`kind:` is the kind of the opening button, `side:` and `align:` where the
list opens. For an opener that is not a button, build your own; it is
given a function that opens and closes the list, and whether it is open:

```dart
Menu('Sort', items: sorts, opener: (toggle, open) => Chip('Sort', chosen: open, onTap: toggle))
```

A menu is for things to *do*. To choose one value of several, use
[`Select`](choosing-from-many-a-date-or-a-time.md), which shows what is
chosen.

## Anchored: a panel of your own

`Tooltip` and `Menu` are both built on `Anchored`, and so can a popover, a
dropdown or a hint of your own be. It floats a panel next to its child
while `open` is true:

```dart
final Cell<bool> showNote = state(false);

Anchored(
  open: showNote(),
  onClose: () => showNote.set(false),
  side: .below,
  align: .start,
  panel: () => Box(
    [Text('Rest the bag a week before opening.')],
    style: const Style(fill: .surface, border: .border, radius: 12, shadow: 6),
  ),
  child: Button('Why wait?', kind: .secondary, onTap: () => showNote.set(true)),
)
```

What it does for you:

* The panel is drawn above everything else on the screen and follows its
  anchor when the screen scrolls or changes size.
* It opens on `side` when it fits there, on the opposite side when that
  has more room, and never runs off the edge of the screen.
* `onClose` is called on a tap outside both the panel and the anchor, and
  on Escape. Set `open` to false there.
* `matchWidth: true` makes the panel at least as wide as the anchor, as a
  dropdown under a field is.
* `side: .start` and `.end` follow the direction of the language.
* It fades in with the theme's timing, and not at all when the device
  asks for reduced motion.

The panel is yours: what it looks like, and what moves focus into it.
