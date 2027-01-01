# Lists put in order by hand

```dart
final tasks = state(['Kite', 'Line', 'Gloves']);

ListOf(tasks(), taskRow, onMove: (from, to) {
  final all = [...tasks()];
  all.insert(to, all.removeAt(from));
  tasks.set(all);
})
```

With `onMove`, the rows of a list can be put in another order. A finger
held on a row picks it up; it is dropped where it is let go, and the other
rows make room as it passes. `onMove` is told where the row was and where
it is now, counted in the new order, so the two lines above are all it
takes to change the list.

The rows are told apart by their items, so no two items may be equal. A
header and a footer stay where they are. A list in sections cannot be
reordered.

A drag cannot be done by a screen reader, so each row offers it "Move up"
and "Move down" (in the app's language), which call `onMove` the same way.

On a page written by `featherline_html` each row has a grip at its end: it
is dragged with the pointer, and with the keyboard on it the up and down
arrow keys move the row one place.

With Quill, `drag-held "<row>" 0 <pixels>` moves a row; `carry` does the
same and keeps hold of it, for a `picture` of the row in the air, until
`let-go`.
