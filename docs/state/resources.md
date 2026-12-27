# Resources

A resource is data that comes from somewhere else: a server, a file, a
slow calculation. It knows that it is loading, that it failed, how to
try again and how to refresh, so no screen has to.

```dart
final todos = resource(fetchTodos);

Future<List<Todo>> fetchTodos() => server.get('/todos', shape: todoShape.list);
```

Nothing is fetched until something shows the resource.

## On screen

```dart
Widget todosView() => Page(title: texts().todos, [
  todos.view((items) => ListOf(items, todoRow)),
]);
```

`view` shows a spinner while loading, the failure with a Try again
button, and your content once there is a value. During a refresh the
old value stays on screen.

## In logic

```dart
todos();          // Loading, Ready or Failed
todos.data;       // the value, or null
todos.error;      // what went wrong, or null
todos.reload();   // fetch again; the old value stays until the new one arrives
todos.mutate((all) => [...all, added]);   // change what is shown, without fetching
```

`mutate` is how a screen shows a change at once while the write is on
its way: see [Working offline](../device/working-offline.md).

## It follows what it reads

State read by the fetch function before its first `await` is a
dependency. When that state changes the resource fetches again, and a
late answer to the older request is ignored.

```dart
final query = state('');
final results = resource(() => server.get('/search', query: {'q': query()}, shape: hitShape.list));
```

Typing into `query` searches again; no listener is written.

## Options

| | |
|---|---|
| `retries: 2` | tries again before failing, with a short wait between |
| `cache: 'todos'` | keeps the last value on the device, shows it at the next start while loading, and keeps showing it if loading fails |
| `shape: todoShape.list` | how the value is kept on the device; needed with `cache:` for your own types |
| `when: () => ready()` | fetches only while this holds |
| `staleAfter: Duration(minutes: 5)` | fetches again when shown after this long |

A resource about the signed-in user is made through the session,
`session.resource(...)`: it is then fetched only while someone is signed
in and forgotten, also on the device, at sign-out. See
[The signed-in user](the-signed-in-user.md).

## A resource for one screen

A resource that depends on a screen's argument is made by a function in
the logic file and kept by the screen:

```dart
Resource<Repo> repoAt(String path) => session.resource(() => fetchRepo(path));   // logic

Widget repoView(String path) {
  final repo = keep('repo', () => repoAt(path));                                  // screen
  return Page(title: path, [repo.view((value) => Text(value.description))]);
}
```

It is let go when the screen closes.

## In examples and tests

```dart
example('loaded', [todos.withData(sampleTodos)]),
example('loading', [todos.pending()]),
example('failed', [todos.failing()]),
```

For lists that load page by page, see
[Lists that load page by page](lists-that-load-page-by-page.md).
