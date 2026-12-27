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
Switch(wifi(), label: texts().wifi, onChanged: wifi.set)
Check(todo.done, label: todo.title, onChanged: (done) => setDone(todo, done))

Choose(sort, label: texts().sortBy, options: {
  Sort.newest: texts().newestFirst,
  Sort.oldest: texts().oldestFirst,
})
```

`Switch` is a setting that takes effect at once. `Check` marks an item
done or chosen. `Choose` shows a few options side by side with the
chosen one marked, bound to state like `Input`.

For many options, a date or a time, see
[Choosing from many, a date, or a time](choosing-from-many-a-date-or-a-time.md).
For rules and sending, see [Forms](../state/forms.md).
