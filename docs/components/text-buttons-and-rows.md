# Text, buttons and rows

The components most screens are made of.

## Text

```dart
Text(texts().welcome, kind: .title)
Text(todo.notes, maxLines: 2)
Text(texts().failed, color: tokens.danger)
```

| `kind:` | For |
|---|---|
| `.title` | the one big line of a screen |
| `.heading` | the start of a section |
| `.body` | everything else (default) |
| `.caption` | small secondary text, in the muted colour |

Sizes follow the device's text size setting. `maxLines` cuts with an
ellipsis.

### Words that differ inside a line

```dart
Text.rich([
  Span('Fly '),
  Span('further', look: TextLook(weight: FontWeight.w800, ink: .primary)),
  Span(' this spring.'),
], kind: .heading)
```

Each `Span` takes the look of the whole with its own on top, and the
line wraps as one. For a link inside a sentence, use `Markdown`. For
looks of your own, see
[Text of your own](styles-any-look-in-one-value.md#text-of-your-own).

## Button

```dart
Button(texts().save, onTap: form.action)
Button(texts().cancel, onTap: back, kind: .secondary)
Button(texts().delete, onTap: remove, kind: .danger)
```

`kind:` is `.primary` (default), `.secondary` or `.danger`. A button
with `onTap: null` is disabled, which is how a form that is busy or not
ready switches its button off: `form.action` is null then. Every button
is at least 48 by 48 to the touch, shows a focus ring for keyboards and
is announced by screen readers with its label.

## Tile

A row of a list: a title, and optionally a second line, something before
and something after.

```dart
Tile(repo.name,
  subtitle: repo.description,
  leading: Icon(folder),
  trailing: Text('${repo.stars}', kind: .caption),
  onTap: repoScreen.go(repo),
  selected: repo == chosen())
```

With `onTap` the whole row is the control.

## ListOf

A list of values you already have. It builds only the rows on screen.

```dart
ListOf(todos, (todo) => Tile(todo.title), empty: texts().nothingYet)
```

For data that loads, use `resource.view(...)` or `paged.list(...)`
instead; they add loading, failure, refresh and further pages. See
[Lists that load page by page](../state/lists-that-load-page-by-page.md),
[Lists in sections](../state/lists-in-sections.md) and
[Scrolling a list to an item](../state/scrolling-a-list-to-an-item.md).

## Check and Switch

```dart
Check(todo.done, label: todo.title, onChanged: (done) => setDone(todo, done))
Switch(wifi(), label: texts().wifi, onChanged: wifi.set)
```

(Each goes in a row, as shown below.)

A `Check` marks one of many as done or chosen. A `Switch` is a setting
that takes effect at once. Both need a label, which is what a screen
reader says.

Both show only the control itself. The label is for screen readers alone,
and the words a person sees come from the row the control sits in:

```dart
Tile(todo.title, leading: Check(todo.done, label: todo.title, onChanged: (done) => setDone(todo, done)))
Tile(texts().wifi, trailing: Switch(wifi(), label: texts().wifi, onChanged: wifi.set))
```

## Message and Spinner

```dart
Message(texts().noResults, detail: texts().tryAnotherWord,
    action: texts().clear, onAction: () => query.set(''))
Spinner()
```

`Message` is the centred text of an empty or failed state, with an
optional button. You rarely write either: a resource's `view` and a
list's `list` show a spinner, an error with Try again and an empty
message by themselves.

## BackButton

`Page` shows a Back arrow by itself. `BackButton()` is the same arrow
for a screen that draws its own header, and `back` is the function, for
`Button(texts().cancel, onTap: back)`.
