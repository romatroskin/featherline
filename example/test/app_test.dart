import 'package:flutter/widgets.dart' show EditableText, SizedBox;
import 'package:flutter_test/flutter_test.dart';
import 'package:kite/kite.dart';
import 'package:todo_example/main.dart';

/// Drives the running app the way a person would: search, toggle a todo,
/// open it and come back.
void main() {
  testWidgets('search, toggle, open a todo and go back', (WidgetTester tester) async {
    final Override loaded = todos.withData(sampleTodos);
    loaded.apply();

    await tester.pumpWidget(App(title: 'Todos', home: todoList, screens: [todoDetail]));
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
    expect(find.text('Back'), findsOneWidget);

    // Back returns to the list.
    await tester.tap(find.text('Back'));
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
}
