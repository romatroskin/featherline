import 'package:featherline/featherline.dart';
import 'package:featherline_plume/featherline_plume.dart';
import 'package:flutter/widgets.dart' show EditableText, Size, SizedBox;
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('browses examples, undoes what was typed, switches theme', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 900);
    addTearDown(tester.view.reset);

    final name = state('');
    final items = resource(() async => <String>['real']);
    final list = screen(
      '/list',
      () => Page(title: 'List', [items.view((all) => ListOf(all, (String s) => Tile(s)))]),
      examples: [
        example('two', [items.withData(['Alpha', 'Beta'])]),
        example('none', [items.withData(<String>[])]),
      ],
    );
    final form = screen('/form', () => Page(title: 'Form', [Input(name, label: 'Name')]));

    await tester.pumpWidget(Plume([list, form]));
    await tester.pump(const Duration(milliseconds: 300));

    // The first example of the first screen shows, and the sidebar lists
    // every example, including the implicit one of a screen that has none.
    expect(find.text('Alpha'), findsOneWidget);
    expect(find.text('two'), findsOneWidget);
    expect(find.text('none'), findsOneWidget);
    expect(find.text('default'), findsOneWidget);

    // Picking another example swaps the data it shows.
    await tester.tap(find.text('none'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Alpha'), findsNothing);
    expect(find.text('Nothing here yet'), findsOneWidget);

    // The framed screen is live, and Reset undoes what was done to it.
    await tester.tap(find.text('default'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.enterText(find.byType(EditableText), 'typed');
    await tester.pump();
    expect(name(), 'typed');
    await tester.tap(find.text('Reset'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(name(), '');

    // The theme toggle changes the tokens the framed screen sees.
    expect(TokenTheme.of(tester.element(find.text('Form'))), Tokens.light);
    await tester.tap(find.text('Dark'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(TokenTheme.of(tester.element(find.text('Form'))), Tokens.dark);

    // Closing the gallery leaves the app's data as it found it.
    await tester.pumpWidget(const SizedBox.shrink());
    expect(items.peek(), isA<Loading<List<String>>>());
  });
}
