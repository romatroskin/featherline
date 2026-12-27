# Forms

```dart
final title = field('', [required(), maxLength(80)]);
final newTodo = form([title], submit: () async {
  await api.create(title());
});

Input(title, label: 'Title');            // shows the error under the field
Button('Save', onTap: newTodo.action);   // disabled while submitting
```

A field is state with rules. Its error shows once the user has changed the
field and left it, or tried to submit. `submit` runs only when every field
is valid, cannot run twice at once, and records what it throws in
`submitError`.
