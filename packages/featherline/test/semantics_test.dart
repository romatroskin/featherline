import 'package:featherline/featherline.dart';
import 'package:flutter_test/flutter_test.dart';

/// Each control should be exactly one node in the accessibility tree: one
/// thing for a screen reader to land on, with its label.
void main() {
  final done = state(false);
  final query = state('');
  final home = screen(
    '/',
    () => Page(
      title: 'Home',
      actions: [Button('Add', onTap: () {})],
      [
        Input(query, label: 'Search'),
        Tile(
          'Buy milk',
          onTap: () {},
          trailing: Check(done(), label: 'Done: Buy milk', onChanged: done.set),
        ),
      ],
    ),
  );

  void expectOneNodeEach(String where) {
    for (final String label in <String>['Home', 'Add', 'Search', 'Buy milk', 'Done: Buy milk']) {
      expect(
        find.semantics.byLabel(RegExp('^${RegExp.escape(label)}\$')),
        findsOne,
        reason: '"$label" should be one accessibility node $where',
      );
    }
  }

  testWidgets('one accessibility node per control in a running app', (WidgetTester tester) async {
    final SemanticsHandle semantics = tester.ensureSemantics();
    await tester.pumpWidget(App(home: home));
    await tester.pump(const Duration(milliseconds: 400));
    expectOneNodeEach('in an app');
    semantics.dispose();
  });

  testWidgets('one accessibility node per control inside a preview', (WidgetTester tester) async {
    final SemanticsHandle semantics = tester.ensureSemantics();
    await tester.pumpWidget(Preview(tokens: Tokens.light, child: home.preview(const Example('default'))));
    await tester.pump(const Duration(milliseconds: 400));
    expectOneNodeEach('in a preview');
    await tester.pumpWidget(const SizedBox.shrink());
    semantics.dispose();
  });
}
