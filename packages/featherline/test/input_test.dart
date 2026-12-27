import 'package:flutter/widgets.dart' show EditableText;
import 'package:flutter_test/flutter_test.dart';
import 'package:featherline/featherline.dart';

void main() {
  testWidgets('tapping the field opens the keyboard; typing and state stay in step', (
    WidgetTester tester,
  ) async {
    final query = state('');
    final home = screen(
      '/',
      () => Page(title: 'Search', [Input(query, label: 'Search', hint: 'Find a todo')]),
    );

    await tester.pumpWidget(App(home: home));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Find a todo'), findsOneWidget);
    expect(tester.testTextInput.isVisible, isFalse);

    await tester.tap(find.byType(EditableText));
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.testTextInput.isVisible, isTrue, reason: 'a tap should open the keyboard');

    await tester.enterText(find.byType(EditableText), 'milk');
    await tester.pump();
    expect(query(), 'milk');
    expect(find.text('Find a todo'), findsNothing);

    query.set('eggs');
    await tester.pump();
    expect(find.text('eggs'), findsOneWidget);
  });

  testWidgets('the keyboard\'s Done key calls onSubmit, and a null one does nothing', (WidgetTester tester) async {
    final name = state('');
    final ready = state(false);
    var sent = 0;
    final home = screen(
      '/',
      () => Page(title: 'Sign in', [Input(name, label: 'Name', onSubmit: ready() ? () => sent++ : null)]),
    );

    await tester.pumpWidget(App(home: home));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byType(EditableText));
    await tester.pump(const Duration(milliseconds: 400));

    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(sent, 0);

    ready.set(true);
    await tester.pump();
    await tester.tap(find.byType(EditableText));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(sent, 1);
  });
}
