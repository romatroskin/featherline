import 'package:flutter/widgets.dart' show EditableText, Size, SizedBox;
import 'package:flutter_test/flutter_test.dart';
import 'package:featherline/featherline.dart';
import 'package:todo_example/main.dart';

/// Drives the running app the way a person would: search, toggle a todo,
/// open it and come back.
void usePhone(WidgetTester tester) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('search, toggle, open a todo and go back', (WidgetTester tester) async {
    usePhone(tester);
    final Override loaded = todos.withData(sampleTodos);
    loaded.apply();

    await tester.pumpWidget(App(title: 'Todos', home: todoList, screens: allScreens));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Buy milk'), findsOneWidget);
    expect(find.text('Call the dentist'), findsOneWidget);

    // Search narrows the list, clearing it brings everything back.
    await tester.enterText(find.byType(EditableText), 'milk');
    await tester.pump();
    expect(find.text('Buy milk'), findsOneWidget);
    expect(find.text('Call the dentist'), findsNothing);

    await tester.enterText(find.byType(EditableText), '');
    await tester.pump();
    expect(find.text('Call the dentist'), findsOneWidget);

    // The first checkbox belongs to "Buy milk", which starts not done.
    expect(todos.data!.first.done, isFalse);
    await tester.tap(find.byType(Check).first);
    await tester.pump();
    expect(todos.data!.first.done, isTrue);

    // Tapping a title opens the detail screen with its notes.
    await tester.tap(find.text('Buy milk'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Oat, two cartons.'), findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget);

    // Back returns to the list.
    await tester.tap(find.byType(BackButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Oat, two cartons.'), findsNothing);
    expect(find.text('Call the dentist'), findsOneWidget);

    // Take the app down before the real data source comes back, so the
    // test never starts a real fetch.
    await tester.pumpWidget(const SizedBox.shrink());
    loaded.restore();
    query.set('');
  });

  testWidgets('add a todo through the form', (WidgetTester tester) async {
    usePhone(tester);
    final Override loaded = todos.withData(sampleTodos);
    loaded.apply();

    await tester.pumpWidget(App(title: 'Todos', home: todoList, screens: allScreens));
    await tester.pump(const Duration(milliseconds: 400));

    await tester.tap(find.text('Add'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('New todo'), findsOneWidget);
    expect(find.text('Give the todo a title'), findsNothing);

    // Saving an empty form shows the error and stays on the form.
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(find.text('Give the todo a title'), findsOneWidget);
    expect(todos.data!.length, sampleTodos.length);

    // Fixing the field clears the error as the user types.
    await tester.enterText(find.byType(EditableText).first, 'Water the plants');
    await tester.pump();
    expect(find.text('Give the todo a title'), findsNothing);

    // Saving a valid form adds the todo and returns to the list.
    await tester.tap(find.text('Save'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('New todo'), findsNothing);
    expect(find.text('Water the plants'), findsOneWidget);
    expect(todos.data!.length, sampleTodos.length + 1);
    expect(newTitle(), '');

    await tester.pumpWidget(const SizedBox.shrink());
    loaded.restore();
  });

  testWidgets('on a tablet a todo opens beside the list', (WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1024, 768);
    addTearDown(tester.view.reset);
    final Journal journal = openJournal();
    final Override loaded = todos.withData(sampleTodos);
    loaded.apply();

    await tester.pumpWidget(App(title: 'Todos', home: todoList, screens: allScreens));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Nothing selected'), findsOneWidget);

    // Tapping a todo shows it beside the list. The list stays, and there is
    // no Back button because nothing was opened on top.
    await tester.tap(find.text('Buy milk'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Oat, two cartons.'), findsOneWidget);
    expect(find.text('Call the dentist'), findsOneWidget);
    expect(find.byType(BackButton), findsNothing);
    expect(find.text('Nothing selected'), findsNothing);
    expect(todoDetail.shown(), 1);

    // Picking another todo replaces the one shown.
    await tester.tap(find.text('Plan the trip to Oaxaca'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Flights first, then the hotel.'), findsOneWidget);
    expect(find.text('Oat, two cartons.'), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    loaded.restore();
    journal.rollback();
  });

  testWidgets('changes are saved and come back on the next start', (WidgetTester tester) async {
    usePhone(tester);
    final store = MemoryStore();
    final Override loaded = todos.withData(sampleTodos);
    loaded.apply();

    await tester.pumpWidget(App(title: 'Todos', home: todoList, screens: allScreens, store: store));
    await tester.pump(const Duration(milliseconds: 400));
    expect(store.read('todos'), isNull);

    await tester.tap(find.byType(Check).first);
    await tester.pump();
    expect(store.read('todos'), contains('"title":"Buy milk","done":true'));

    await tester.pumpWidget(const SizedBox.shrink());
    loaded.restore();

    // A new store with the same contents stands in for a restart.
    useStore(MemoryStore());
    expect(savedTodos(), isNull);
    useStore(MemoryStore(store.contents));
    expect(savedTodos()!.first.done, isTrue);
    expect(savedTodos()!.length, sampleTodos.length);

    useStore(MemoryStore());
  });

  testWidgets('the device screen counts, keeps a secret and queues a write', (
    WidgetTester tester,
  ) async {
    usePhone(tester);
    final Override loaded = todos.withData(sampleTodos);
    loaded.apply();
    final store = MemoryStore();
    final secrets = MemoryStore();
    outbox.retryDelay = null;

    await tester.pumpWidget(
      App(title: 'Todos', home: todoList, screens: allScreens, store: store, secrets: secrets),
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Device'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    await tester.tap(find.text('Count up'));
    await tester.pump();
    expect(find.text('Count: 1. It is still here after a restart.'), findsOneWidget);
    expect(store.read('device.count'), '1');

    await tester.tap(find.text('Save a secret'));
    await tester.pump();
    expect(find.text('A secret is saved in the keychain.'), findsOneWidget);
    expect(secrets.read('device.secret'), isNotNull);
    expect(store.read('device.secret'), isNull);

    // With the server switched off a change waits; switched on, it goes.
    serverReachable.set(false);
    await tester.pump();
    await tester.ensureVisible(find.text('Send a change'));
    await tester.tap(find.text('Send a change'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Waiting to send: 1'), findsOneWidget);
    serverReachable.set(true);
    await outbox.flush();
    await tester.pump();
    expect(find.text('Nothing waiting. Sent so far: 1'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    loaded.restore();
    outbox.reset();
    serverReachable.set(true);
    changesSent.set(0);
    useStore(MemoryStore());
    useSecretStore(MemoryStore());
  });
}
