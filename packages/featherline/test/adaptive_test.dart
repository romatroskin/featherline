import 'dart:async';

import 'package:featherline/featherline.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pumpAt(WidgetTester tester, double width, Screen0 home, {Tokens? tokens}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = Size(width, 800);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(App(home: home, light: tokens ?? Tokens.light));
    await tester.pump(const Duration(milliseconds: 400));
  }

  group('Adaptive', () {
    Screen0 adaptive({bool fullWidth = false}) => screen(
      '/',
      () => Page(title: 'Adaptive', fullWidth: fullWidth, [
        Adaptive(
          compact: () => Text('compact layout'),
          medium: () => Text('medium layout'),
          expanded: () => Text('expanded layout'),
        ),
      ]),
    );

    testWidgets('a phone gets the compact layout', (WidgetTester tester) async {
      await pumpAt(tester, 390, adaptive());
      expect(find.text('compact layout'), findsOneWidget);
    });

    testWidgets('it measures the space it is given, not the screen', (WidgetTester tester) async {
      // A page keeps its content to 640 wide, so on a 1200 wide screen the
      // space inside it is still medium.
      await pumpAt(tester, 1200, adaptive());
      expect(find.text('medium layout'), findsOneWidget);
    });

    testWidgets('a full-width page on a wide screen gets the expanded layout', (WidgetTester tester) async {
      await pumpAt(tester, 1200, adaptive(fullWidth: true));
      expect(find.text('expanded layout'), findsOneWidget);
    });

    testWidgets('a size without a layout uses the next smaller one', (WidgetTester tester) async {
      final home = screen(
        '/',
        () => Page(title: 'Adaptive', fullWidth: true, [Adaptive(compact: () => Text('compact layout'))]),
      );
      await pumpAt(tester, 1200, home);
      expect(find.text('compact layout'), findsOneWidget);
    });
  });

  group('Grid', () {
    Screen0 grid({bool fullWidth = false}) => screen(
      '/',
      () => Page(title: 'Grid', fullWidth: fullWidth, [
        Grid([for (var i = 0; i < 6; i++) Text('Item $i')]),
      ]),
    );

    int columns(WidgetTester tester) =>
        <double>{for (var i = 0; i < 6; i++) tester.getTopLeft(find.text('Item $i')).dx}.length;

    testWidgets('two columns on a phone', (WidgetTester tester) async {
      await pumpAt(tester, 390, grid());
      expect(columns(tester), 2);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a few children that fill share the whole width', (WidgetTester tester) async {
      await pumpAt(
        tester,
        1200,
        screen(
          '/',
          () => const Page(title: 'Grid', fullWidth: true, [
            Grid(minItemWidth: 200, fill: true, [Text('First'), Text('Second')]),
          ]),
        ),
      );
      // Two columns, though five would fit: the second starts past the middle.
      expect(tester.getTopLeft(find.text('First')).dy, tester.getTopLeft(find.text('Second')).dy);
      expect(tester.getTopLeft(find.text('Second')).dx, greaterThan(590));
      expect(tester.takeException(), isNull);
    });

    testWidgets('and are one over the other where only one fits', (WidgetTester tester) async {
      await pumpAt(
        tester,
        390,
        screen(
          '/',
          () => const Page(title: 'Grid', [
            Grid(minItemWidth: 300, fill: true, [Text('First'), Text('Second')]),
          ]),
        ),
      );
      expect(tester.getTopLeft(find.text('Second')).dy, greaterThan(tester.getTopLeft(find.text('First')).dy));
      expect(tester.getTopLeft(find.text('Second')).dx, tester.getTopLeft(find.text('First')).dx);
    });

    testWidgets('more columns when there is more room', (WidgetTester tester) async {
      await pumpAt(tester, 1200, grid(fullWidth: true));
      expect(columns(tester), 6);
      expect(tester.takeException(), isNull);
    });
  });

  group('a view in a page that scrolls', () {
    testWidgets('is as tall as what it shows, waiting and loaded', (WidgetTester tester) async {
      final gate = Completer<List<String>>();
      final items = resource(() => gate.future);
      final home = screen(
        '/',
        () => Page(title: 'Long', [
          const Text('Above'),
          Styled(child: items.view((all) => Column([for (final String one in all) Text(one)]))),
          const Text('Below'),
          for (var i = 0; i < 40; i++) Text('Line $i'),
        ]),
      );
      await pumpAt(tester, 390, home);
      expect(tester.takeException(), isNull);
      expect(find.byType(Spinner), findsOneWidget);
      expect(tester.getTopLeft(find.text('Below')).dy, greaterThan(tester.getBottomLeft(find.byType(Spinner)).dy - 1));

      gate.complete(<String>['Alpha', 'Beta']);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
      expect(find.byType(Spinner), findsNothing);
      expect(tester.getTopLeft(find.text('Alpha')).dy, greaterThan(tester.getTopLeft(find.text('Above')).dy));
      expect(tester.getTopLeft(find.text('Below')).dy, greaterThan(tester.getTopLeft(find.text('Beta')).dy));

      // The page scrolls: what was off the end comes into view.
      await tester.drag(find.text('Below'), const Offset(0, -300));
      await tester.pump();
      expect(tester.getTopLeft(find.text('Below')).dy, lessThan(0));
    });

    testWidgets('and says what went wrong there, with a way to try again', (WidgetTester tester) async {
      var tries = 0;
      final items = resource<List<String>>(() async {
        tries++;
        if (tries == 1) {
          throw StateError('no network');
        }
        return <String>['Alpha'];
      });
      final home = screen(
        '/',
        () => Page(title: 'Long', [
          const Text('Above'),
          Styled(child: items.view((all) => Column([for (final String one in all) Text(one)]))),
          const Text('Below'),
        ]),
      );
      await pumpAt(tester, 390, home);
      expect(tester.takeException(), isNull);
      expect(find.text('Try again'), findsOneWidget);
      await tester.tap(find.text('Try again'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Alpha'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('motion', () {
    testWidgets('a loaded list fades in over the tokens\' duration', (WidgetTester tester) async {
      final gate = Completer<List<String>>();
      final items = resource(() => gate.future);
      final home = screen('/', () => Page(title: 'Items', [items.view((all) => ListOf(all, (String s) => Tile(s)))]));
      await pumpAt(tester, 390, home);
      expect(find.byType(Spinner), findsOneWidget);

      gate.complete(<String>['Alpha']);
      await tester.pump();
      await tester.pump();
      // Mid-fade: the new content is there and the spinner has not left yet.
      expect(find.text('Alpha'), findsOneWidget);
      expect(find.byType(Spinner), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(Spinner), findsNothing);
      items.dispose();
    });

    testWidgets('with motion set to zero the change is immediate', (WidgetTester tester) async {
      final gate = Completer<List<String>>();
      final items = resource(() => gate.future);
      final home = screen('/', () => Page(title: 'Items', [items.view((all) => ListOf(all, (String s) => Tile(s)))]));
      await pumpAt(tester, 390, home, tokens: Tokens.light.copyWith(motion: Duration.zero));
      gate.complete(<String>['Alpha']);
      await tester.pump();
      await tester.pump();
      await tester.pump();
      expect(find.text('Alpha'), findsOneWidget);
      expect(find.byType(Spinner), findsNothing);
      items.dispose();
    });
  });
}
