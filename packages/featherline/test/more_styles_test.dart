import 'package:featherline/featherline.dart';
import 'package:flutter/widgets.dart'
    show AnimatedContainer, BoxDecoration, BorderRadius, ColoredBox, DecoratedBox, Size;
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> open(WidgetTester tester, Widget Function() body, {Styles? styles}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 700);
    addTearDown(tester.view.reset);
    final home = screen('/', () => Page(title: 'Styles', [body()]));
    await tester.pumpWidget(
      App(
        home: home,
        light: styles == null ? Tokens.light : Tokens.light.copyWith(styles: styles),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
  }

  BoxDecoration boxOf(WidgetTester tester, Finder inside) =>
      tester
              .widget<AnimatedContainer>(find.descendant(of: inside, matching: find.byType(AnimatedContainer)).first)
              .decoration!
          as BoxDecoration;

  group('Check', () {
    testWidgets('looks as before when nothing is said', (WidgetTester tester) async {
      await open(
        tester,
        () => Column([Check(true, label: 'On', onChanged: (_) {}), Check(false, label: 'Off', onChanged: (_) {})]),
      );
      expect(boxOf(tester, find.byType(Check).first).color, Tokens.light.primary);
      expect(boxOf(tester, find.byType(Check).last).color, Tokens.light.background);
      expect(boxOf(tester, find.byType(Check).first).borderRadius, BorderRadius.circular(6));
    });

    testWidgets('takes the app\'s style, and its own on top', (WidgetTester tester) async {
      await open(
        tester,
        () => Column([
          Check(true, label: 'App', onChanged: (_) {}),
          Check(
            true,
            label: 'Own',
            onChanged: (_) {},
            style: const Style(selected: Style(fill: .text)),
          ),
        ]),
        styles: const Styles(
          check: Style(
            radius: 12,
            selected: Style(fill: .danger, border: .danger),
          ),
        ),
      );
      expect(boxOf(tester, find.byType(Check).first).color, Tokens.light.danger);
      expect(boxOf(tester, find.byType(Check).first).borderRadius, BorderRadius.circular(12));
      // Its own style wins for the fill and keeps the app's corners.
      expect(boxOf(tester, find.byType(Check).last).color, Tokens.light.text);
      expect(boxOf(tester, find.byType(Check).last).borderRadius, BorderRadius.circular(12));
    });
  });

  group('Switch', () {
    testWidgets('looks as before when nothing is said, and takes a style', (WidgetTester tester) async {
      await open(
        tester,
        () => Column([
          Switch(true, label: 'On', onChanged: (_) {}),
          Switch(false, label: 'Off', onChanged: (_) {}),
          Switch(
            true,
            label: 'Own',
            onChanged: (_) {},
            style: const Style(selected: Style(fill: .danger)),
          ),
        ]),
      );
      expect(boxOf(tester, find.byType(Switch).at(0)).color, Tokens.light.primary);
      expect(boxOf(tester, find.byType(Switch).at(1)).color, Tokens.light.surface);
      expect(boxOf(tester, find.byType(Switch).at(2)).color, Tokens.light.danger);
      expect(tester.getSize(find.byType(AnimatedContainer).first), const Size(52, 32));
    });
  });

  group('Tile', () {
    /// What is drawn behind the row called [title]: around its words, or,
    /// for a highlight wider than the row, beside them in the same tile.
    Finder dressing(String title) => find
        .descendant(
          of: find.ancestor(of: find.text(title), matching: find.byType(Tile)),
          matching: find.byType(DecoratedBox),
        )
        .first;

    testWidgets('a plain row has nothing around it, a selected one is highlighted', (WidgetTester tester) async {
      await open(tester, () => Column([const Tile('Plain'), const Tile('Chosen', selected: true)]));
      expect(find.descendant(of: find.byType(Tile).first, matching: find.byType(DecoratedBox)), findsNothing);
      final BoxDecoration chosen = tester.widget<DecoratedBox>(dressing('Chosen')).decoration as BoxDecoration;
      expect(chosen.color, Tokens.light.surface);
      // Not pushed in: the text of both rows starts at the same place.
      expect(tester.getTopLeft(find.text('Plain')).dx, tester.getTopLeft(find.text('Chosen')).dx);
    });

    testWidgets('takes the app\'s style: a card with padding, and another fill when selected', (
      WidgetTester tester,
    ) async {
      await open(
        tester,
        () => Column([const Tile('Card'), const Tile('Chosen card', selected: true)]),
        styles: const Styles(
          tile: Style(
            fill: .surface,
            border: .border,
            radius: 14,
            padX: .md,
            selected: Style(fill: .primary),
          ),
        ),
      );
      final BoxDecoration card = tester.widget<DecoratedBox>(dressing('Card')).decoration as BoxDecoration;
      expect(card.color, Tokens.light.surface);
      expect(card.borderRadius, BorderRadius.circular(14));
      expect(card.border, isNotNull);
      final BoxDecoration chosen = tester.widget<DecoratedBox>(dressing('Chosen card')).decoration as BoxDecoration;
      expect(chosen.color, Tokens.light.primary);
      expect(tester.takeException(), isNull);
    });
  });

  group('Page', () {
    testWidgets('takes a background and the space at its sides from the app\'s style', (WidgetTester tester) async {
      await open(tester, () => const Text('Hello'));
      final double before = tester.getTopLeft(find.text('Hello')).dx;
      await open(
        tester,
        () => const Text('Hello'),
        styles: const Styles(
          page: Style(fill: .surface, padX: .xl),
        ),
      );
      expect(tester.getTopLeft(find.text('Hello')).dx, greaterThan(before));
      expect(
        tester
            .widget<ColoredBox>(find.descendant(of: find.byType(Page), matching: find.byType(ColoredBox)).first)
            .color,
        Tokens.light.surface,
      );
    });
  });
}
