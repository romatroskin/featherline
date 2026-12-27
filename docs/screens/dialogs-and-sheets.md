# Dialogs and sheets

Three functions that open something over the screen and answer when it
closes. They are called from a control's `onTap`, or from logic; none
needs a context.

## A question

```dart
Future<void> remove(Todo todo) async {
  if (await confirm(texts().deleteThisTodo, detail: todo.title, action: texts().delete, danger: true)) {
    todos.mutate((all) => all.where((t) => t.id != todo.id).toList());
  }
}
```

`confirm` answers true or false. Tapping outside, or going back, answers
false. `action:` names the button that says yes, and `danger: true`
draws it as destructive.

## A notice

```dart
await alert(texts().saved, detail: texts().youCanCloseThis);
```

One button, OK. Use it sparingly: most things worth saying fit on the
screen itself.

## A sheet

Anything else that should sit over the screen: a set of options, a
short form, a picker of your own.

```dart
final Sort? picked = await sheet<Sort>(sortOptions);

Widget sortOptions() => Column([
  Text(texts().sortBy, kind: .heading),
  for (final sort in Sort.values) Tile(sort.label, onTap: () => close(sort)),
]);
```

A sheet slides up from the bottom on a phone and sits in the middle of
a wide window. Its content is a named function that reads state like a
screen's body, and `keep` inside it lasts until it closes.
`close(result)` hands the result back to whoever opened it; tapping
outside gives null.

`Select`, `DateInput` and `TimeInput` are built from sheets, and are
usually what is wanted: see
[Choosing from many, a date, or a time](../components/choosing-from-many-a-date-or-a-time.md).

## In examples

A dialog or sheet is opened by a tap, so an example reaches it with a
walk-through:

```dart
example('sign out asks first', [...]).then([.tap('Sign out'), .see('Sign out of this device?')])
```
