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

A `view` takes the space left on the page, as a list does. Use one for
the part that needs the data. For a small extra above it, read the value
instead: `if (todos().data case final all?) Progress(...)`. Two views on
one page share the space, and the second starts halfway down.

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

## One resource per key

Data that exists once per id, such as a profile per user or a repository
per path, is a resource per key:

```dart
final repoAt = session.resources<String, Repo>(
  (path) => server.get('/repos/$path', shape: repoShape),
  cache: 'repo', shape: repoShape,
);

Widget repoView(String path) => Page(title: path, [
  repoAt(path).view((repo) => Text(repo.description)),
]);
```

`repoAt(path)` gives the resource for that key: a new one the first
time, the same one after that, with what it has already loaded. Going
back to a screen shows its data at once, and two screens showing the
same key share one fetch.

At most `keep:` of them are held, 20 unless told otherwise. Asking for
one more lets go of the one used longest ago, together with what it kept
on the device, so neither memory nor storage grows without end.
`repoAt.forget(path)` lets go of one by hand.

## A resource for one visit of a screen

When the data should not outlive the screen, make the resource in a
function and keep it in the screen:

```dart
Resource<Thread> threadOf(IssueRef ref) => session.resource(() => fetchThread(ref));   // logic

Widget issueView(IssueRef ref) {
  final thread = keep('thread', () => threadOf(ref));                               // screen
  return Page(title: ref.title, [thread.view(threadPart)]);
}
```

It is let go when the screen closes, and opening the screen again starts
fresh. Choose this for something that changes often and should be fresh
on every visit; choose a resource per key for something worth having at
hand when the user comes back.

## In examples and tests

```dart
example('loaded', [todos.withData(sampleTodos)]),
example('loading', [todos.pending()]),
example('failed', [todos.failing()]),
```

For lists that load page by page, see
[Lists that load page by page](lists-that-load-page-by-page.md).
