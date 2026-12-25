import 'package:featherline/featherline.dart';

// --- Data -----------------------------------------------------------------

class const Todo(final int id, final String title, final bool done, [final String notes = '']) {
  Todo toggled() => Todo(id, title, !done, notes);
}

const List<Todo> sampleTodos = <Todo>[
  Todo(1, 'Buy milk', false, 'Oat, two cartons.'),
  Todo(2, 'Call the dentist', true),
  Todo(3, 'Plan the trip to Oaxaca', false, 'Flights first, then the hotel.'),
];

/// Stands in for a real backend so the example runs anywhere.
Future<List<Todo>> fetchTodos() async {
  await Future<void>.delayed(const Duration(milliseconds: 600));
  return sampleTodos;
}

// --- State ----------------------------------------------------------------

final todos = resource(fetchTodos, retries: 1);
final query = state('');

final visibleTodos = computed(() {
  final String text = query().trim().toLowerCase();
  final List<Todo> all = todos.data ?? const <Todo>[];
  return text.isEmpty ? all : all.where((t) => t.title.toLowerCase().contains(text)).toList();
});

void toggle(Todo todo) => todos.mutate(
  (all) => <Todo>[for (final t in all) t.id == todo.id ? t.toggled() : t],
);

// --- New todo form --------------------------------------------------------

final newTitle = field('', [required('Give the todo a title'), maxLength(80)]);
final newNotes = field('');

final FormGroup newTodoForm = form([newTitle, newNotes], submit: () async {
  todos.mutate((all) {
    final int nextId = all.fold(0, (max, t) => t.id > max ? t.id : max) + 1;
    return <Todo>[...all, Todo(nextId, newTitle().trim(), false, newNotes().trim())];
  });
  newTodoForm.reset();
  back();
});

// --- Screens --------------------------------------------------------------

final Screen0 todoList = screen(
  '/',
  () => Page(title: 'Todos', actions: [Button('Add', onTap: newTodo.go())], [
    Input(query, label: 'Search', hint: 'Find a todo'),
    todos.view(
      (_) => ListOf(
        visibleTodos(),
        (t) => Tile(
          t.title,
          subtitle: t.done ? 'Done' : null,
          trailing: Check(t.done, label: 'Done: ${t.title}', onChanged: (_) => toggle(t)),
          onTap: todoDetail.go(t.id),
        ),
        empty: 'No todos match',
      ),
    ),
  ]),
  examples: [
    example('loaded', [todos.withData(sampleTodos)]),
    example('empty', [todos.withData(const <Todo>[])]),
    example('loading', [todos.pending()]),
    example('failed', [todos.failing('No connection')]),
    example('searching', [todos.withData(sampleTodos)]).then([
      .enter('Search', 'milk'),
      .see('Buy milk'),
      .gone('Call the dentist'),
    ]),
    example('open a todo', [todos.withData(sampleTodos)]).then([
      .tap('Buy milk'),
      .see('Oat, two cartons.'),
      .tap('Back'),
      .see('Call the dentist'),
    ]),
  ],
);

final Screen1<int> todoDetail = screenOf<int>(
  '/todos/:id',
  (id) => Page(title: 'Todo', [
    todos.view((all) {
      final Todo? todo = all.where((t) => t.id == id).firstOrNull;
      if (todo == null) {
        return Message('This todo no longer exists', action: 'Back to the list', onAction: back);
      }
      return Column([
        Text(todo.title, kind: .heading),
        if (todo.notes.isNotEmpty) Text(todo.notes),
        Row([
          Check(todo.done, label: 'Done', onChanged: (_) => toggle(todo)),
          Text(todo.done ? 'Done' : 'Not done yet'),
        ]),
      ]);
    }),
  ]),
  examples: [
    example('open', [todos.withData(sampleTodos)], 1),
    example('missing', [todos.withData(sampleTodos)], 999),
  ],
);

final Screen0 newTodo = screen(
  '/new',
  () => Page(title: 'New todo', [
    Input(newTitle, label: 'Title', hint: 'What needs doing?'),
    Input(newNotes, label: 'Notes', hint: 'Optional'),
    Button('Save', onTap: newTodoForm.action),
  ]),
  examples: [
    example('blank'),
    example('invalid', [newTitle.touchedWith('')]),
    example('filled', [newTitle.withValue('Water the plants'), newNotes.withValue('Sundays')]),
    example('save empty').then([
      .tap('Save'),
      .see('Give the todo a title'),
      .enter('Title', 'Water the plants'),
      .gone('Give the todo a title'),
    ]),
  ],
);

// --- App ------------------------------------------------------------------

/// Every screen of the app, for the root and for the check tool.
final List<Screen> allScreens = <Screen>[todoList, todoDetail, newTodo];

void main() => runApp(App(title: 'Todos', home: todoList, screens: allScreens));
