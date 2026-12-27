# Dialogs and sheets

```dart
if (await confirm('Delete this expense?', action: 'Delete', danger: true)) {
  remove(expense);
}

await alert('Saved');

final Sort? picked = await sheet<Sort>(sortOptions);

Widget sortOptions() => Column([
  Text(texts().sortBy, kind: .heading),
  for (final sort in Sort.values) Tile(sort.label, onTap: () => close(sort)),
]);
```

`confirm` answers true or false; tapping outside or going back answers
false. A `sheet` slides up from the bottom on a phone and sits in the
middle on a wide screen; its content is tracked like a screen body, `keep`
inside it lasts until it closes, and `close(result)` hands the result back.
