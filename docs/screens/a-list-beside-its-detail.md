# A list beside its detail

```dart
final todoList = screen('/', todoListView, detail: todoDetail);

Widget todoListView() => Page(title: 'Todos', [
  ListOf(todos, (t) => Tile(
    t.title,
    onTap: todoDetail.go(t.id),
    selected: todoDetail.shown() == t.id,
  )),
]);
```

Naming the detail screen is all it takes. On a phone `todoDetail.go(id)`
opens the todo on top, with a Back button. From 720 wide, the same call
shows it beside the list, the list stays, and `back()` closes it.
`todoDetail.shown()` says which item is showing, to highlight its row.
