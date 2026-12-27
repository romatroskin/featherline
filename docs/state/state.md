# State

State is a value the screen follows. There are no classes to write, no
`setState`, no `BuildContext` and nothing to dispose.

```dart
final count = state(0);

count();                        // read it
count.set(1);                   // change it
count.update((n) => n + 1);     // change it from what it was
```

Whatever reads a value by calling it is told when the value changes. A
screen that calls `count()` is drawn again; one that does not is left
alone.

## Values worked out from others

```dart
final todos = state<List<Todo>>(const []);
final query = state('');

final visible = computed(() =>
    todos().where((t) => t.title.contains(query())).toList());
```

`computed` runs again when something it read has changed, and only when
someone is reading it. It cannot be set.

## Changing state

A change is a plain function, written wherever the logic lives:

```dart
void toggle(Todo todo) {
  todos.set([for (final t in todos()) t.id == todo.id ? t.toggled() : t]);
}
```

Values are replaced, not edited in place: set a new list, do not add to
the old one. That is what lets everything that read it know.

## Doing something when state changes

```dart
final saver = effect(() {
  save(todos());                // runs now, and again whenever todos changes
});
saver.dispose();                // stop
```

An `effect` is for work that is not a value: writing to a log, starting
a timer. A screen does not need one to stay up to date.

## Three finer tools

```dart
batch(() {                      // several changes, one redraw
  first.set('Ana');
  last.set('Torres');
});

count.peek();                   // read without following
untracked(() => count());       // the same, for a block
```

## Where state is declared

| Declared | Lives |
|---|---|
| at the top level | as long as the app |
| through the session, `session.state(...)` | while someone is signed in |
| in a screen, `keep('name', () => state(...))` | for one visit of the screen |

See [How long state lives](how-long-state-lives.md). State that should
survive a restart is [`stored`](saved-state.md).

## Drawing only part of a screen again

A screen is drawn again as a whole when state it read changes, which is
right nearly always. For a value that changes many times a second,
`Watch(() => Text('${ticks()}'))` limits the redraw to that one piece.

## In examples and tests

`count.withValue(12)` puts a value in place for a screen example, and
takes it out again afterwards:

```dart
example('at twelve', [count.withValue(12)])
```
