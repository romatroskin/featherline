# Screens and navigation

A screen is a place in the app: a path, the function that builds it, and
examples of the states it can be in.

```dart
final todoList = screen('/', todoListView, examples: [...]);
final todoDetail = screenOf<int>('/todos/:id', todoDetailView, examples: [...]);

Widget todoListView() => Page(title: texts().todos, [...]);
Widget todoDetailView(int id) => Page(title: texts().todo, [...]);
```

The body is a named function, not a closure written in place, so that
hot reload shows an edit to it.

## Going somewhere

```dart
Tile(todo.title, onTap: todoDetail.go(todo.id))   // opens /todos/7
Button(texts().settings, onTap: settings.go())
Button(texts().cancel, onTap: back)
```

`go` gives the callback a control wants, and its argument is checked by
the compiler: `todoDetail.go('seven')` does not compile. There are no
route names to mistype and no context to pass.

## The path is the link

`/todos/7` is the screen's address, which is what a deep link or a
notification opens. A `String`, `int`, `double` or `bool`
argument is read from the path and written to it with nothing more to
say. For a type of your own, say how:

```dart
final repoScreen = screenOf<RepoRef>('/repos/:owner/:name', repoView,
  fromPath: (p) => RepoRef(p['owner']!, p['name']!),
  toPath: (r) => {'owner': r.owner, 'name': r.name},
);
```

A screen takes no argument or one. Several values travel as one type,
as `RepoRef` does here.

## The app

```dart
final List<Screen> allScreens = [todoList, todoDetail, settings];

void main() => runApp(App(title: 'Todos', home: todoList, screens: [todoDetail, settings]));
```

`home` is where the app opens. The list of every screen is also what
the check, the pictures and the gallery are given.

## Related

* A screen only for signed-in users: [Guards](guards.md).
* A bar of tabs: [Tabs](tabs.md).
* Questions and panels over a screen: [Dialogs and sheets](dialogs-and-sheets.md).
* A list with its detail beside it on a wide window:
  [A list beside its detail](a-list-beside-its-detail.md).
* The states a screen can be in:
  [Examples and the check tool](../check/examples-and-the-check-tool.md).
