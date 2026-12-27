# Dialogs and sheets

Functions that put something over the screen. They are called from a control's `onTap`; none needs a context.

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

## A toast

```dart
toast(texts().archived, action: texts().undo, onAction: () => restore(todo));
```

A line at the bottom of the screen that goes away by itself after a few
seconds and does not stop the user. It is for something that already
happened: saved, copied, archived. The optional button is usually Undo.
A new toast replaces the one on screen, and a screen reader announces it
when it appears.

Something that went wrong and stays wrong does not belong in a toast,
because it disappears: show that on the screen, where the user can act
on it.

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

## A drawer

```dart
Button(texts().menu, onTap: () => drawer(menu))

Widget menu() => Column([
  Text(texts().appName, kind: .heading),
  Tile(texts().inbox, onTap: () { close(); inbox.go()(); }),
  Tile(texts().settings, onTap: () { close(); settings.go()(); }),
]);
```

A panel that slides in from the side where reading starts and fills the
height of the screen, for a menu of places or a set of filters. Like a
sheet, its content is a named function, `close(result)` hands a result
back, and a tap outside closes it.

An app with a few top-level places is better served by
[tabs](tabs.md), which keep them in sight; a drawer hides them behind a
button.

## In examples

A dialog or sheet is opened by a tap, so an example reaches it with a
walk-through:

```dart
example('sign out asks first', [...]).then([.tap('Sign out'), .see('Sign out of this device?')])
```
