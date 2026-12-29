# Inputs

A text field is bound to a piece of state or a form's field. There is no
controller to create or dispose.

```dart
final query = state('');
final email = field('', [required(), validEmail()]);

Input(query, label: texts().search, hint: texts().findATodo)
Input(email, label: texts().email, kind: .email)
Input(password, label: texts().password, kind: .password)
Input(notes, label: texts().notes, lines: 4)
```

Typing changes the state; changing the state changes the text. Given a
field, the input shows its error underneath.

| Argument | |
|---|---|
| `label:` | shown above the field and said by screen readers; required |
| `hint:` | shown inside while the field is empty |
| `kind:` | `.text`, `.email`, `.number`, `.phone`, `.url` or `.password`: picks the keyboard, and `.password` hides what is typed |
| `lines:` | more than one makes a field that grows with its text, where Return adds a line |
| `onSubmit:` | called on Return or the keyboard's Done key in a field of one line: `onSubmit: form.action` |
| `style:` | a [Style](styles-any-look-in-one-value.md) for this field alone |

## Selecting and editing

Text is selected the way the platform does it: a double tap or a long
press selects a word, handles extend the selection (bars on iOS, drops
on Android), and a menu offers Cut, Copy, Paste and Select all. A mouse
drags to select and the usual keyboard shortcuts work.

## Yes or no, and one of a few

```dart
Tile(texts().wifi, trailing: Switch(wifi(), label: texts().wifi, onChanged: wifi.set))
Tile(todo.title, leading: Check(todo.done, label: todo.title, onChanged: (done) => setDone(todo, done)))

Choose(sort, label: texts().sortBy, options: {
  Sort.newest: texts().newestFirst,
  Sort.oldest: texts().oldestFirst,
})
```

`Switch` is a setting that takes effect at once. `Check` marks an item
done or chosen. Both show only the control itself: the label is for
screen readers, and the words a person sees come from the row it sits in,
as in `Tile(title, leading: Check(...))`. `Choose` shows a few options side by side with the
chosen one marked, bound to state like `Input`.

## A few choices side by side

```dart
final filter = state(IssueFilter.open);

Segments(filter, label: texts().show, options: {
  IssueFilter.open: texts().open,
  IssueFilter.closed: texts().closed,
  IssueFilter.all: texts().all,
})
```

`Segments` puts the options in one row with the chosen one filled. The
label is not shown; it is what a screen reader says before each option.
It is the control for a filter over a list, and for tabs inside a page:

```dart
Segments(part, label: texts().section, options: {Part.about: texts().about, Part.reviews: texts().reviews}),
switch (part()) { Part.about => aboutPart(), Part.reviews => reviewsPart() },
```

The options share the width equally. For more than four or five, or for
long texts, use `Choose` or `Select`.

For many options, a date or a time, see
[Choosing from many, a date, or a time](choosing-from-many-a-date-or-a-time.md).
For rules and sending, see [Forms](../state/forms.md).
