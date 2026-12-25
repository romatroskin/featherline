import 'package:featherline/featherline.dart';
import 'package:featherline_notifications/featherline_notifications.dart';

// --- Texts ----------------------------------------------------------------

/// Every text the app shows. A language that leaves one out does not
/// compile.
class const Texts({
  required final String todos,
  required final String add,
  required final String search,
  required final String findATodo,
  required final String done,
  required final String notDoneYet,
  required final String Function(String title) doneFor,
  required final String noTodosMatch,
  required final String todo,
  required final String noLongerExists,
  required final String backToTheList,
  required final String newTodo,
  required final String title,
  required final String whatNeedsDoing,
  required final String notes,
  required final String optional,
  required final String save,
  required final String giveItATitle,
  required final String device,
  required final String savedState,
  required final String Function(int count) savedCount,
  required final String countUp,
  required final String secretHeading,
  required final String secretSaved,
  required final String noSecret,
  required final String saveASecret,
  required final String forgetIt,
  required final String camera,
  required final String cameraAllowed,
  required final String allowCamera,
  required final String cameraBlocked,
  required final String openSettings,
  required final String notifications,
  required final String notifyNow,
  required final String notifyInFiveSeconds,
  required final String reminderTitle,
  required final String reminderBody,
  required final String sync,
  required final String serverReachable,
  required final String sendAChange,
  required final String Function(int count) changesWaiting,
  required final String Function(int count) changesSent,
});

final texts = localized<Texts>({
  'en': Texts(
    todos: 'Todos',
    add: 'Add',
    search: 'Search',
    findATodo: 'Find a todo',
    done: 'Done',
    notDoneYet: 'Not done yet',
    doneFor: (title) => 'Done: $title',
    noTodosMatch: 'No todos match',
    todo: 'Todo',
    noLongerExists: 'This todo no longer exists',
    backToTheList: 'Back to the list',
    newTodo: 'New todo',
    title: 'Title',
    whatNeedsDoing: 'What needs doing?',
    notes: 'Notes',
    optional: 'Optional',
    save: 'Save',
    giveItATitle: 'Give the todo a title',
    device: 'Device',
    savedState: 'Saved state',
    savedCount: (count) => 'Count: $count. It is still here after a restart.',
    countUp: 'Count up',
    secretHeading: 'Secret',
    secretSaved: 'A secret is saved in the keychain.',
    noSecret: 'No secret is saved.',
    saveASecret: 'Save a secret',
    forgetIt: 'Forget it',
    camera: 'Camera permission',
    cameraAllowed: 'The camera is allowed.',
    allowCamera: 'Allow camera',
    cameraBlocked: 'The camera is blocked. Only the settings can change that.',
    openSettings: 'Open settings',
    notifications: 'Notifications',
    notifyNow: 'Notify now',
    notifyInFiveSeconds: 'Notify in 5 seconds',
    reminderTitle: 'Buy milk',
    reminderBody: 'Tap to open the todo.',
    sync: 'Offline writes',
    serverReachable: 'Server reachable',
    sendAChange: 'Send a change',
    changesWaiting: (count) => 'Waiting to send: $count',
    changesSent: (count) => 'Nothing waiting. Sent so far: $count',
  ),
  'es': Texts(
    todos: 'Tareas',
    add: 'Añadir',
    search: 'Buscar',
    findATodo: 'Busca una tarea',
    done: 'Hecha',
    notDoneYet: 'Pendiente',
    doneFor: (title) => 'Hecha: $title',
    noTodosMatch: 'Ninguna tarea coincide',
    todo: 'Tarea',
    noLongerExists: 'Esta tarea ya no existe',
    backToTheList: 'Volver a la lista',
    newTodo: 'Nueva tarea',
    title: 'Título',
    whatNeedsDoing: '¿Qué hay que hacer?',
    notes: 'Notas',
    optional: 'Opcional',
    save: 'Guardar',
    giveItATitle: 'Ponle un título a la tarea',
    device: 'Equipo',
    savedState: 'Estado guardado',
    savedCount: (count) => 'Cuenta: $count. Sigue aquí tras reiniciar.',
    countUp: 'Sumar uno',
    secretHeading: 'Secreto',
    secretSaved: 'Hay un secreto guardado en el llavero.',
    noSecret: 'No hay ningún secreto guardado.',
    saveASecret: 'Guardar un secreto',
    forgetIt: 'Olvidarlo',
    camera: 'Permiso de cámara',
    cameraAllowed: 'La cámara está permitida.',
    allowCamera: 'Permitir cámara',
    cameraBlocked: 'La cámara está bloqueada. Solo se cambia en los ajustes.',
    openSettings: 'Abrir ajustes',
    notifications: 'Notificaciones',
    notifyNow: 'Notificar ahora',
    notifyInFiveSeconds: 'Notificar en 5 segundos',
    reminderTitle: 'Comprar leche',
    reminderBody: 'Toca para abrir la tarea.',
    sync: 'Escrituras sin conexión',
    serverReachable: 'Servidor disponible',
    sendAChange: 'Enviar un cambio',
    changesWaiting: (count) => 'Pendientes de enviar: $count',
    changesSent: (count) => 'Nada pendiente. Enviados: $count',
  ),
});

/// The languages the app is written in.
const List<String> appLocales = <String>['en', 'es'];

// --- Data -----------------------------------------------------------------

class const Todo(final int id, final String title, final bool done, [final String notes = '']) {
  Todo toggled() => Todo(id, title, !done, notes);

  Map<String, Object?> toJson() => {'id': id, 'title': title, 'done': done, 'notes': notes};

  static Todo fromJson(Object? json) {
    final map = json as Map<String, Object?>;
    return Todo(map['id']! as int, map['title']! as String, map['done']! as bool, map['notes']! as String);
  }
}

const List<Todo> sampleTodos = <Todo>[
  Todo(1, 'Buy milk', false, 'Oat, two cartons.'),
  Todo(2, 'Call the dentist', true),
  Todo(3, 'Plan the trip to Oaxaca', false, 'Flights first, then the hotel.'),
];

/// The todos as they were last changed on this device. They are saved on
/// every change and are still there after the app restarts.
final savedTodos = stored<List<Todo>?>(
  'todos',
  null,
  toJson: (all) => all?.map((t) => t.toJson()).toList(),
  fromJson: (json) => (json as List<Object?>?)?.map(Todo.fromJson).toList(),
);

/// Stands in for a real backend so the example runs anywhere.
Future<List<Todo>> fetchTodos() async {
  await Future<void>.delayed(const Duration(milliseconds: 600));
  return savedTodos.peek() ?? sampleTodos;
}

// --- State ----------------------------------------------------------------

final todos = resource(fetchTodos, retries: 1);
final query = state('');

final visibleTodos = computed(() {
  final String text = query().trim().toLowerCase();
  final List<Todo> all = todos.data ?? const <Todo>[];
  return text.isEmpty ? all : all.where((t) => t.title.toLowerCase().contains(text)).toList();
});

void toggle(Todo todo) {
  todos.mutate((all) => <Todo>[for (final t in all) t.id == todo.id ? t.toggled() : t]);
  savedTodos.set(todos.data);
}

// --- New todo form --------------------------------------------------------

// The rule is a function so its message follows the language in effect.
final newTitle = field('', [
  (String value) => value.trim().isEmpty ? texts().giveItATitle : null,
  maxLength(80),
]);
final newNotes = field('');

final FormGroup newTodoForm = form([newTitle, newNotes], submit: () async {
  todos.mutate((all) {
    final int nextId = all.fold(0, (max, t) => t.id > max ? t.id : max) + 1;
    return <Todo>[...all, Todo(nextId, newTitle().trim(), false, newNotes().trim())];
  });
  savedTodos.set(todos.data);
  newTodoForm.reset();
  back();
});

// --- Screens --------------------------------------------------------------

final Screen0 todoList = screen(
  '/',
  () => Page(
    title: texts().todos,
    actions: [
      Button(texts().device, kind: .secondary, onTap: device.go()),
      Button(texts().add, onTap: newTodo.go()),
    ],
    [
    Input(query, label: texts().search, hint: texts().findATodo),
    todos.view(
      (_) => ListOf(
        visibleTodos(),
        (t) => Tile(
          t.title,
          subtitle: t.done ? texts().done : null,
          trailing: Check(t.done, label: texts().doneFor(t.title), onChanged: (_) => toggle(t)),
          onTap: todoDetail.go(t.id),
          // On a wide screen the todo opens beside the list; mark which one.
          selected: todoDetail.shown() == t.id,
        ),
        empty: texts().noTodosMatch,
      ),
    ),
    ],
  ),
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
    // On a phone this opens the todo on top; on a tablet, beside the list.
    example('open a todo', [todos.withData(sampleTodos)]).then([
      .tap('Buy milk'),
      .see('Oat, two cartons.'),
    ]),
  ],
  detail: todoDetail,
);

final Screen1<int> todoDetail = screenOf<int>(
  '/todos/:id',
  (id) => Page(title: texts().todo, [
    todos.view((all) {
      final Todo? todo = all.where((t) => t.id == id).firstOrNull;
      if (todo == null) {
        return Message(texts().noLongerExists, action: texts().backToTheList, onAction: back);
      }
      return Column([
        Text(todo.title, kind: .heading),
        if (todo.notes.isNotEmpty) Text(todo.notes),
        Row([
          Check(todo.done, label: texts().done, onChanged: (_) => toggle(todo)),
          Text(todo.done ? texts().done : texts().notDoneYet),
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
  () => Page(title: texts().newTodo, [
    Input(newTitle, label: texts().title, hint: texts().whatNeedsDoing),
    Input(newNotes, label: texts().notes, hint: texts().optional),
    Button(texts().save, onTap: newTodoForm.action),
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

// --- Device ---------------------------------------------------------------

// One of each thing that lives on the device, to try on a real phone.
final tapCount = stored('device.count', 0);
final demoSecret = secret('device.secret');
final cameraAccess = permission(.camera);
final serverReachable = state(true);
final changesSent = state(0);

/// Stands in for a write to a server that can be switched off.
final sendChange = queued('device.change', (int amount) async {
  if (!serverReachable.peek()) {
    throw StateError('The server cannot be reached');
  }
  changesSent.update((n) => n + amount);
});

final Screen0 device = screen(
  '/device',
  () => Page(title: texts().device, [
    Text(texts().savedState, kind: .heading),
    Text(texts().savedCount(tapCount())),
    Button(texts().countUp, onTap: () => tapCount.update((n) => n + 1)),

    Text(texts().secretHeading, kind: .heading),
    Text(demoSecret() == null ? texts().noSecret : texts().secretSaved),
    if (demoSecret() == null)
      Button(texts().saveASecret, onTap: () => demoSecret.set('open sesame'))
    else
      Button(texts().forgetIt, onTap: demoSecret.clear),

    Text(texts().camera, kind: .heading),
    ...switch (cameraAccess()) {
      .granted || .limited => [Text(texts().cameraAllowed)],
      .blocked => [
        Text(texts().cameraBlocked),
        Button(texts().openSettings, onTap: cameraAccess.openSettings),
      ],
      .denied || .unknown => [Button(texts().allowCamera, onTap: cameraAccess.request)],
    },

    Text(texts().notifications, kind: .heading),
    Button(
      texts().notifyNow,
      onTap: () => notify(texts().reminderTitle, body: texts().reminderBody, id: 'device-now', open: '/todos/1'),
    ),
    Button(
      texts().notifyInFiveSeconds,
      onTap: () => notify(
        texts().reminderTitle,
        body: texts().reminderBody,
        at: DateTime.now().add(const Duration(seconds: 5)),
        id: 'device-later',
        open: '/todos/1',
      ),
    ),

    Text(texts().sync, kind: .heading),
    Row([
      Check(
        serverReachable(),
        label: texts().serverReachable,
        onChanged: (reachable) {
          serverReachable.set(reachable);
          if (reachable) {
            outbox.flush();
          }
        },
      ),
      Text(texts().serverReachable),
    ]),
    Button(texts().sendAChange, onTap: () => sendChange(1)),
    Text(outbox.waiting == 0 ? texts().changesSent(changesSent()) : texts().changesWaiting(outbox.waiting)),
  ]),
  examples: [
    example('fresh', [cameraAccess.withValue(.denied)]),
    example('camera allowed', [cameraAccess.withValue(.granted)]),
    example('camera blocked', [cameraAccess.withValue(.blocked)]),
    example('secret saved', [cameraAccess.withValue(.denied), demoSecret.withValue('open sesame')]),
    example('count up', [cameraAccess.withValue(.denied), tapCount.withValue(0)]).then([
      .tap('Count up'),
      .see('Count: 1. It is still here after a restart.'),
    ]),
  ],
);

// --- App ------------------------------------------------------------------

/// Every screen of the app, for the root and for the check tool.
final List<Screen> allScreens = <Screen>[todoList, todoDetail, newTodo, device];

Future<void> main() async {
  await useDeviceNotifications();
  runApp(App(title: 'Todos', home: todoList, screens: allScreens));
}
