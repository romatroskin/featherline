# Working offline

Two additions make a screen work without a connection.

**Reads.** Give a resource or a paged list a cache name and what it last
had is kept on the device. The next start shows it at once while fresh
data loads, and keeps showing it if loading fails. A paged list keeps the
items loaded so far, up to sixty.

```dart
final todos = resource(
  () => api.list('/todos'),
  cache: 'todos',
  toJson: (all) => [for (final t in all) t.toJson()],
  fromJson: (json) => [for (final t in json as List) Todo.fromJson(t)],
);
```

**Writes.** Declare a write with `queued` and call it like a function. It
is sent at once when that works. When it does not, it is kept, also across
restarts, and sent later in the order the writes were made: after a wait
that grows from two seconds to a minute, when the app starts, and when it
returns to the front.

```dart
final addTodo = queued(
  'addTodo',
  (Todo todo) => api.post('/todos', todo.toJson()),
  toJson: (todo) => todo.toJson(),
  fromJson: Todo.fromJson,
);

todos.mutate((all) => [...all, todo]);   // show it now
addTodo(todo);                           // send it now or when possible
```

While writes are waiting, a cached resource keeps what the user sees
instead of replacing it with a server answer that does not include those
writes yet. When the last one has been sent, cached resources load again.

`outbox` tells the user what is going on:

```dart
if (outbox.waiting > 0) Text('${outbox.waiting} changes waiting to sync'),
for (final f in outbox.failed)
  Tile(f.error, trailing: Button('Discard', onTap: () => outbox.discard(f))),
```

A write the server refuses must not be retried for ever. Throw `Rejected`
from the send function, or pass `rejectIf: (error) => ...`, and the write
moves to `outbox.failed`, where the app can `retry` or `discard` it. Any
other error counts as "no connection" and is retried.

A refused write was usually shown to the user before the server answered.
`onRejected` is called with it, so the app can put back what it showed:

```dart
final setDone = queued('setDone', api.setDone, shape: doneChangeShape,
  onRejected: (change, error) => todos.reload());
```

When only the latest of several writes matters, say what a write is
about, and a new one takes the place of one still waiting:

```dart
final setStar = queued('setStar', api.setStarred, shape: starChangeShape,
  about: (change) => change.repo);   // star, unstar, star offline: one request
```

Two limits. The server should accept the same write twice without harm,
because a write whose answer was lost is sent again. And a waiting write
goes out only after the code that declares it has run, so declare `queued`
writes in files the first screen uses.
