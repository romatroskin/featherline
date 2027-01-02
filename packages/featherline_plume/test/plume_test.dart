import 'package:featherline/featherline.dart';
import 'package:featherline_plume/featherline_plume.dart';
import 'package:flutter/widgets.dart' show EditableText, Size, SizedBox;
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('browses examples, undoes what was typed, switches theme', (WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 900);
    addTearDown(tester.view.reset);

    final name = state('');
    final items = resource(() async => <String>['real']);
    final list = screen(
      '/list',
      () => Page(title: 'List', [items.view((all) => ListOf(all, (String s) => Tile(s)))]),
      examples: [
        example('two', [
          items.withData(['Alpha', 'Beta']),
        ]),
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

    // The gallery's own controls stay reachable by screen readers while a
    // screen is being previewed.
    final SemanticsHandle semantics = tester.ensureSemantics();
    await tester.pump();
    expect(find.bySemanticsLabel('Reset'), findsWidgets);
    expect(find.bySemanticsLabel('Dark'), findsWidgets);
    semantics.dispose();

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

  testWidgets('on a phone the preview fills the space and the list opens from a button', (WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);

    final home = screen('/', () => Page(title: 'Home', [Text('Body')]));
    final about = screen('/about', () => Page(title: 'About', [Text('About body')]));

    await tester.pumpWidget(Plume([home, about]));
    await tester.pump(const Duration(milliseconds: 300));

    // No phone frame inside a phone: the screen gets nearly the full width.
    expect(tester.getSize(find.byType(Preview)).width, greaterThan(340));
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Screens'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('/about'), findsOneWidget);

    await tester.tap(find.text('default').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('About body'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('shows a screen folded, with a pane on each side of the fold', (WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1400, 1000);
    addTearDown(tester.view.reset);

    final orders = screen(
      '/orders',
      () => Page(title: 'Orders', fullWidth: true, [
        Panes(start: () => const Text('the list'), end: () => const Text('the order')),
      ]),
    );
    await tester.pumpWidget(Plume([orders]));
    await tester.pump(const Duration(milliseconds: 300));
    // On a phone there is room for one pane.
    expect(find.text('the order'), findsNothing);

    await tester.tap(find.text('Book'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('the list'), findsOneWidget);
    expect(find.text('the order'), findsOneWidget);
    expect(tester.getTopLeft(find.text('the list')).dx, lessThan(tester.getTopLeft(find.text('the order')).dx));
  });
}
