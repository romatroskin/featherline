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
  required final String due,
  required final String noDate,
  required final String atTime,
  required final String anyTime,
  required final String priority,
  required final String low,
  required final String normal,
  required final String high,
  required final String tips,
  required final List<String> tipList,
  required final String Function(String date) dueOn,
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

// A function, not a value, so that editing a text shows on hot reload.
Texts texts() => byLanguage<Texts>({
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
    due: 'Due',
    noDate: 'No date',
    atTime: 'At',
    anyTime: 'Any time',
    priority: 'Priority',
    low: 'Low',
    normal: 'Normal',
    high: 'High',
    tips: 'Tips',
    tipList: [
      'Saved state survives a restart.',
      'A secret is kept in the keychain.',
      'Writes made offline are sent later.',
    ],
    dueOn: _dueOnEn,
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
    due: 'Fecha límite',
    noDate: 'Sin fecha',
    atTime: 'Hora',
    anyTime: 'A cualquier hora',
    priority: 'Prioridad',
    low: 'Baja',
    normal: 'Normal',
    high: 'Alta',
    tips: 'Consejos',
    tipList: [
      'El estado guardado sobrevive a un reinicio.',
      'Un secreto se guarda en el llavero.',
      'Lo escrito sin conexión se envía después.',
    ],
    dueOn: _dueOnEs,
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

class const Todo(
  final int id,
  final String title,
  final bool done, [
  final String notes = '',
  final DateTime? due,
  final String priority = 'normal',
]) {
  Todo toggled() => Todo(id, title, !done, notes, due, priority);
}

String _dueOnEn(String date) => 'Due $date';
String _dueOnEs(String date) => 'Para el $date';

/// How a todo is written as JSON and read back.
final todoShape = shape<Todo>(
  Todo.new,
  {
    'id': (t) => t.id,
    'title': (t) => t.title,
    'done': (t) => t.done,
    'notes': (t) => t.notes,
    'due': (t) => t.due,
    'priority': (t) => t.priority,
  },
  using: {'due': date.orNull},
);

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
  shape: todoShape.list.orNull,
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
  return text.isEmpty
      ? all
      : all.where((t) => t.title.toLowerCase().contains(text)).toList();
});

void toggle(Todo todo) {
  todos.mutate(
    (all) => <Todo>[for (final t in all) t.id == todo.id ? t.toggled() : t],
  );
  savedTodos.set(todos.data);
}

// --- New todo form --------------------------------------------------------

// The rule is a function so its message follows the language in effect.
final newTitle = field('', [
  (String value) => value.trim().isEmpty ? texts().giveItATitle : null,
  maxLength(80),
]);
final newNotes = field('');
final newDue = field<DateTime?>(null);
final newTime = field<Time?>(null);
final newPriority = field('normal');

/// The day a todo is due, at the time chosen if there is one.
DateTime? dueAt(DateTime? day, Time? time) =>
    day == null ? null : (time?.on(day) ?? day);

final FormGroup newTodoForm = form(
  [newTitle, newNotes, newDue, newTime, newPriority],
  submit: () async {
    todos.mutate((all) {
      final int nextId = all.fold(0, (max, t) => t.id > max ? t.id : max) + 1;
      return <Todo>[
        ...all,
        Todo(
          nextId,
          newTitle().trim(),
          false,
          newNotes().trim(),
          dueAt(newDue(), newTime()),
          newPriority(),
        ),
      ];
    });
    savedTodos.set(todos.data);
    newTodoForm.reset();
    back();
  },
);

// --- Screens --------------------------------------------------------------

// Each screen's body is a named function. Hot reload picks up edits to a
// named function; it cannot reach a function written inline in a `final`.

final Screen0 todoList = screen(
  '/',
  todoListView,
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
    example('open a todo', [
      todos.withData(sampleTodos),
    ]).then([.tap('Buy milk'), .see('Oat, two cartons.')]),
  ],
  detail: todoDetail,
);

Widget todoListView() => Page(
  title: texts().todos,
  actions: [
    Button(texts().device, kind: .secondary, onTap: device.go()),
    Button(texts().add, onTap: newTodo.go()),
  ],
  [
    Input(query, label: texts().search, hint: texts().findATodo),
    // How much of the list is done. Read from the resource, not shown with a
    // second `view`: a view takes the space left on the page, and two of them
    // would share it, leaving the list halfway down.
    if (todos().data case final all? when all.isNotEmpty)
      Progress(
        all.where((t) => t.done).length / all.length,
        label: texts().done,
      ),
    todos.view(
      (_) => ListOf(
        visibleTodos(),
        // Pulled aside, a row offers to mark the todo done or not done; the
        // check at its end does the same for those who do not pull.
        (t) => Swipe(
          end: [
            SwipeAction(
              t.done ? texts().notDoneYet : texts().done,
              onTap: () => toggle(t),
            ),
          ],
          child: Tile(
            t.title,
            subtitle: t.done ? texts().done : null,
            trailing: Check(
              t.done,
              label: texts().doneFor(t.title),
              onChanged: (_) => toggle(t),
            ),
            onTap: todoDetail.go(t.id),
            // On a wide screen the todo opens beside the list; mark which one.
            selected: todoDetail.shown() == t.id,
          ),
        ),
        empty: texts().noTodosMatch,
      ),
    ),
  ],
);

final Screen1<int> todoDetail = screenOf<int>(
  '/todos/:id',
  todoDetailView,
  examples: [
    example('open', [todos.withData(sampleTodos)], 1),
    example('missing', [todos.withData(sampleTodos)], 999),
  ],
);

Widget todoDetailView(int id) => Page(title: texts().todo, [
  todos.view((all) {
    final Todo? todo = all.where((t) => t.id == id).firstOrNull;
    if (todo == null) {
      return Message(
        texts().noLongerExists,
        action: texts().backToTheList,
        onAction: back,
      );
    }
    return Column([
      Text(todo.title, kind: .heading),
      if (todo.notes.isNotEmpty) Text(todo.notes),
      if (todo.due case final DateTime due)
        Text(texts().dueOn(formatDate(due)), kind: .caption),
      Row([
        Check(todo.done, label: texts().done, onChanged: (_) => toggle(todo)),
        Text(todo.done ? texts().done : texts().notDoneYet),
      ]),
    ]);
  }),
]);

final Screen0 newTodo = screen(
  '/new',
  newTodoView,
  examples: [
    example('blank'),
    example('invalid', [newTitle.touchedWith('')]),
    example('filled', [
      newTitle.withValue('Water the plants'),
      newNotes.withValue('Sundays'),
    ]),
    example('due and urgent', [
      newTitle.withValue('File the taxes'),
      newDue.withValue(DateTime(2027, 4, 15)),
      newTime.withValue(const Time(9, 30)),
      newPriority.withValue('high'),
    ]),
    example('choose a priority')
        .then([.tap('Normal'), .tap('High'), .see('High'), .gone('Low')]),
    example('save empty').then([
      .tap('Save'),
      .see('Give the todo a title'),
      .enter('Title', 'Water the plants'),
      .gone('Give the todo a title'),
    ]),
  ],
);

Widget newTodoView() => Page(title: texts().newTodo, [
  Input(newTitle, label: texts().title, hint: texts().whatNeedsDoing),
  Input(newNotes, label: texts().notes, hint: texts().optional),
  DateInput(newDue, label: texts().due, hint: texts().noDate, clearable: true),
  TimeInput(
    newTime,
    label: texts().atTime,
    hint: texts().anyTime,
    step: 15,
    clearable: true,
  ),
  Select(
    newPriority,
    label: texts().priority,
    options: {
      'low': texts().low,
      'normal': texts().normal,
      'high': texts().high,
    },
  ),
  Button(texts().save, onTap: newTodoForm.action),
]);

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
  deviceView,
  examples: [
    example('fresh', [cameraAccess.withValue(.denied)]),
    example('camera allowed', [cameraAccess.withValue(.granted)]),
    example('camera blocked', [cameraAccess.withValue(.blocked)]),
    example('secret saved', [
      cameraAccess.withValue(.denied),
      demoSecret.withValue('open sesame'),
    ]),
    example('count up', [
      cameraAccess.withValue(.denied),
      tapCount.withValue(0),
    ]).then([
      .tap('Count up'),
      .see('Count: 1. It is still here after a restart.'),
    ]),
  ],
);

// Tall enough for three lines, which the longest tip takes in Spanish or
// with large text.
Widget tipCard(String tip) => Box(
  style: const Style(fill: .surface, radius: 12, padX: .lg),
  center: true,
  [Text(tip, maxLines: 4)],
);

Widget deviceView() => Page(title: texts().device, [
  Pager(texts().tipList, tipCard, label: texts().tips, height: 140, peek: 0.12),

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
    .denied ||
    .unknown => [Button(texts().allowCamera, onTap: cameraAccess.request)],
  },

  Text(texts().notifications, kind: .heading),
  Button(
    texts().notifyNow,
    onTap: () => notify(
      texts().reminderTitle,
      body: texts().reminderBody,
      id: 'device-now',
      open: '/todos/1',
    ),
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
  Text(
    outbox.waiting == 0
        ? texts().changesSent(changesSent())
        : texts().changesWaiting(outbox.waiting),
  ),
]);

// --- App ------------------------------------------------------------------

/// Every screen of the app, for the root and for the check tool.
final List<Screen> allScreens = <Screen>[todoList, todoDetail, newTodo, device];

Future<void> main() async {
  await useDeviceNotifications();
  runApp(App(title: 'Todos', home: todoList, screens: allScreens));
}
