# Shapes: JSON without writing it twice

Saved state, cached resources and queued writes need to turn your types
into JSON and back. `shape` describes a type once for both directions:

```dart
class const Todo(final int id, final String title, final bool done, [final String notes = '']);

final todoShape = shape<Todo>(Todo.new, {
  'id': (t) => t.id,
  'title': (t) => t.title,
  'done': (t) => t.done,
  'notes': (t) => t.notes,
});

final saved = stored('todos', <Todo>[], shape: todoShape.list);
final todos = resource(fetchTodos, cache: 'todos', shape: todoShape.list);
final addTodo = queued('addTodo', sendTodo, shape: todoShape);
```

List every constructor argument in the constructor's order. Text, numbers,
booleans and null need nothing more; any other field names its shape:

```dart
shape<Task>(Task.new, {
  'title': (t) => t.title,
  'due': (t) => t.due,
  'price': (t) => t.price,
  'tags': (t) => t.tags,
  'owner': (t) => t.owner,
  'priority': (t) => t.priority,
}, using: {
  'due': date,
  'price': decimal,
  'tags': listOf<String>(),
  'owner': userShape,
  'priority': oneOf(Priority.values),
});
```

`.list` and `.orNull` derive the shape of a list or of a nullable value,
and `mapOf` of a map. A field missing from older saved data is passed as
null, or left to its default when it is an optional argument at the end.

There is no code generation, so the match between the field list and the
constructor is found when the app runs, not when it compiles. Give the
check tool a sample and it catches a wrong order, a wrong type or a missing
required field before anything ships:

```dart
checkScreens(screens, shapes: [todoShape.sample(aTodo)]);
```

It cannot catch an optional field the shape forgets to list; that field is
simply not saved. `toJson:` and `fromJson:` written by hand still work
wherever `shape:` does. A constructor with named arguments needs a function in
its place: `shape<Repo>((int id, String owner) => Repo(id: id, owner: owner), {...})`.
