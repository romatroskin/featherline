# Inputs

```dart
Input(email, label: 'Email', kind: .email)
Input(password, label: 'Password', kind: .password)
Input(notes, label: 'Notes', lines: 4)

Switch(wifi(), label: 'Wi-Fi', onChanged: wifi.set)

Choose(sort, label: 'Sort by', options: {
  Sort.newest: 'Newest first',
  Sort.oldest: 'Oldest first',
})
```

`kind` picks the keyboard and hides a password. `lines` makes a field
several lines tall. `Switch` is for a setting that takes effect at once.
`Choose` shows a few options with the chosen one marked, bound to state
like `Input`.
