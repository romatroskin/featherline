import 'package:featherline/featherline.dart';
import 'package:flutter/widgets.dart' show Directionality, SizedBox, TextDirection;
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('app texts and component texts follow the language; right-to-left mirrors', (WidgetTester tester) async {
    // Undo the language changes afterwards so other tests start clean.
    final Journal journal = openJournal();
    final hello = localized({'en': 'Hello', 'es': 'Hola'});
    final name = field('', [required()]);
    final items = resource(() async => <String>[]);
    final home = screen(
      '/',
      () => Page(title: hello(), [Input(name, label: 'Name'), items.view((all) => ListOf(all, (String s) => Tile(s)))]),
    );

    await tester.pumpWidget(App(home: home));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    name.touch();
    await tester.pump();
    expect(find.text('Hello'), findsOneWidget);
    expect(find.text('Nothing here yet'), findsOneWidget);
    expect(find.text('Required'), findsOneWidget);
    expect(Directionality.of(tester.element(find.text('Hello'))), TextDirection.ltr);

    // The app's own text, a component's built-in text and a rule's message
    // all change together.
    setLocale('es');
    await tester.pump();
    await tester.pump();
    expect(find.text('Hola'), findsOneWidget);
    expect(find.text('Aún no hay nada'), findsOneWidget);
    expect(find.text('Obligatorio'), findsOneWidget);
    expect(find.text('Hello'), findsNothing);

    // A language without texts falls back, and a right-to-left one mirrors
    // the layout.
    setLocale('ar');
    await tester.pump();
    await tester.pump();
    expect(find.text('Hello'), findsOneWidget);
    expect(Directionality.of(tester.element(find.text('Hello'))), TextDirection.rtl);

    await tester.pumpWidget(const SizedBox.shrink());
    journal.rollback();
    items.dispose();
  });

  test('the built-in texts and rule messages come in six languages', () {
    final Journal journal = openJournal();
    expect(FeatherlineStrings.builtIn.keys, <String>['en', 'es', 'fr', 'de', 'pt', 'it']);
    expect(ruleTexts.keys, containsAll(FeatherlineStrings.builtIn.keys));
    expect(
      <String>[for (final FeatherlineStrings one in FeatherlineStrings.builtIn.values) one.tryAgain],
      <String>['Try again', 'Reintentar', 'Réessayer', 'Erneut versuchen', 'Tentar novamente', 'Riprova'],
    );
    // A region's tag falls back to its language, for the rules as for the texts.
    setLocale('pt-BR');
    expect(required()(''), 'Obrigatório');
    expect(minLength(3)('ab'), 'Use pelo menos 3 caracteres');
    setLocale('de');
    expect(validEmail()('x'), 'Gib eine gültige E-Mail-Adresse ein');
    journal.rollback();
  });
}
