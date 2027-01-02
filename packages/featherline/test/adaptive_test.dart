import 'dart:async';

import 'package:featherline/featherline.dart';
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter/widgets.dart' show Opacity, Scrollable, ScrollableState, Semantics;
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

  group('a row with something that stretches', () {
    testWidgets('a short text is as wide as it is, and what stretches takes the rest', (WidgetTester tester) async {
      await pumpAt(
        tester,
        390,
        screen(
          '/',
          () => const Page(title: 'Rows', [
            Row([Text('Total'), Spacer(), Text('€360')]),
            Row([Expanded(child: Text('Name')), Text('€45')]),
            Row([Text('Left'), Text('Beside it')]),
          ]),
        ),
      );
      expect(tester.takeException(), isNull);
      final double end = tester.getTopRight(find.text('Name')).dx;
      // The price is at the end of the row, not part of the way along it.
      expect(tester.getTopRight(find.text('€360')).dx, greaterThan(350));
      expect(tester.getTopRight(find.text('€45')).dx, greaterThan(350));
      // What stretches reaches the price.
      expect(end, greaterThan(tester.getTopLeft(find.text('€45')).dx - 20));
      // With nothing that stretches, a row is as it was.
      expect(tester.getTopLeft(find.text('Beside it')).dx, lessThan(220));
    });

    testWidgets('a long text still wraps in the room it is given', (WidgetTester tester) async {
      await pumpAt(
        tester,
        390,
        screen(
          '/',
          () => const Page(title: 'Rows', [
            Row([
              Text('A description long enough that it cannot fit on one line beside anything at all, on a phone'),
              Spacer(),
              Text('€360'),
            ]),
          ]),
        ),
      );
      // Nothing overflows, and the long text is on more than one line.
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.textContaining('A description long')).height, greaterThan(30));
      expect(tester.getTopRight(find.text('€360')).dx, lessThanOrEqualTo(390));
    });
  });

  group('a list put in order by hand', () {
    Screen0 listOf(Cell<List<String>> things, List<(int, int)> moves) => screen(
      '/',
      () => Page(title: 'Order', [
        ListOf(
          things(),
          (String one) => Tile(one),
          header: const Text('Above'),
          footer: const Text('Below'),
          onMove: (int from, int to) {
            moves.add((from, to));
            final List<String> all = [...things()];
            all.insert(to, all.removeAt(from));
            things.set(all);
          },
        ),
      ]),
    );

    List<String> shown(WidgetTester tester) {
      final List<String> names = <String>['Alpha', 'Beta', 'Gamma', 'Delta'];
      names.sort(
        (String a, String b) => tester.getTopLeft(find.text(a)).dy.compareTo(tester.getTopLeft(find.text(b)).dy),
      );
      return names;
    }

    testWidgets('a row held and carried is dropped where it is let go', (WidgetTester tester) async {
      final Cell<List<String>> things = state(const <String>['Alpha', 'Beta', 'Gamma', 'Delta']);
      final List<(int, int)> moves = <(int, int)>[];
      await pumpAt(tester, 390, listOf(things, moves));
      expect(tester.takeException(), isNull);
      expect(shown(tester), <String>['Alpha', 'Beta', 'Gamma', 'Delta']);
      // The header is above the rows and the footer below them.
      expect(tester.getTopLeft(find.text('Above')).dy, lessThan(tester.getTopLeft(find.text('Alpha')).dy));
      expect(tester.getTopLeft(find.text('Below')).dy, greaterThan(tester.getTopLeft(find.text('Delta')).dy));

      final double row = tester.getTopLeft(find.text('Beta')).dy - tester.getTopLeft(find.text('Alpha')).dy;
      final TestGesture finger = await tester.startGesture(tester.getCenter(find.text('Alpha')));
      // Held, as a long press is.
      await tester.pump(const Duration(milliseconds: 700));
      for (int step = 0; step < 8; step++) {
        await finger.moveBy(Offset(0, row * 2.2 / 8));
        await tester.pump(const Duration(milliseconds: 50));
      }
      await finger.up();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      // Told once, with where it was and where it is in the new order.
      expect(moves, <(int, int)>[(0, 2)]);
      expect(things(), <String>['Beta', 'Gamma', 'Alpha', 'Delta']);
      expect(shown(tester), <String>['Beta', 'Gamma', 'Alpha', 'Delta']);
    });

    testWidgets('a row is picked up by the room beside its words too', (WidgetTester tester) async {
      final Cell<List<String>> things = state(const <String>['Alpha', 'Beta', 'Gamma', 'Delta']);
      final List<(int, int)> moves = <(int, int)>[];
      await pumpAt(tester, 390, listOf(things, moves));
      final double row = tester.getTopLeft(find.text('Beta')).dy - tester.getTopLeft(find.text('Alpha')).dy;
      // Far to the right of the word, where the row draws nothing.
      final Offset beside = Offset(340, tester.getCenter(find.text('Alpha')).dy);
      expect(beside.dx, greaterThan(tester.getBottomRight(find.text('Alpha')).dx + 100));
      final TestGesture finger = await tester.startGesture(beside);
      await tester.pump(const Duration(milliseconds: 700));
      for (int step = 0; step < 6; step++) {
        await finger.moveBy(Offset(0, row * 1.2 / 6));
        await tester.pump(const Duration(milliseconds: 50));
      }
      await finger.up();
      await tester.pumpAndSettle();
      expect(moves, <(int, int)>[(0, 1)]);
      expect(things(), <String>['Beta', 'Alpha', 'Gamma', 'Delta']);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a screen reader is given the moves a drag makes', (WidgetTester tester) async {
      final Cell<List<String>> things = state(const <String>['Alpha', 'Beta', 'Gamma', 'Delta']);
      final List<(int, int)> moves = <(int, int)>[];
      await pumpAt(tester, 390, listOf(things, moves));
      Map<String, VoidCallback> offered(String name) {
        final Semantics row = tester
            .widgetList<Semantics>(find.ancestor(of: find.text(name), matching: find.byType(Semantics)))
            .firstWhere((Semantics s) => s.properties.customSemanticsActions != null);
        return <String, VoidCallback>{
          for (final MapEntry<CustomSemanticsAction, VoidCallback> one
              in row.properties.customSemanticsActions!.entries)
            one.key.label!: one.value,
        };
      }

      // The first cannot go up, nor the last down.
      expect(offered('Alpha').keys, <String>['Move down']);
      expect(offered('Delta').keys, <String>['Move up']);
      expect(offered('Beta').keys, <String>['Move up', 'Move down']);
      offered('Gamma')['Move up']!();
      await tester.pumpAndSettle();
      expect(moves, <(int, int)>[(2, 1)]);
      expect(shown(tester), <String>['Alpha', 'Gamma', 'Beta', 'Delta']);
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

  group('a list in a page', () {
    List<String> items(int count) => <String>[for (int i = 0; i < count; i++) 'Item $i'];

    testWidgets('in a column in the page, it fills the room that is left and builds rows as they come', (
      WidgetTester tester,
    ) async {
      await pumpAt(
        tester,
        390,
        screen(
          '/',
          () => Page(title: 'Nested', [
            const Text('Top'),
            Column([const Text('Inner'), ListOf(items(60), (String s) => Tile(s))]),
          ]),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Item 0'), findsOneWidget);
      expect(find.text('Item 59'), findsNothing);
      // The list is what scrolls; what is above it stays.
      final double top = tester.getTopLeft(find.text('Top')).dy;
      await tester.drag(find.text('Item 3'), const Offset(0, -300));
      await tester.pump();
      expect(tester.getTopLeft(find.text('Top')).dy, top);
      expect(find.text('Item 0'), findsNothing);
    });

    testWidgets('in a card on a page that scrolls, it is as tall as its rows', (WidgetTester tester) async {
      await pumpAt(
        tester,
        390,
        screen(
          '/',
          () => Page(title: 'Card', [
            Box([ListOf(items(5), (String s) => Tile(s))]),
            const Text('After'),
          ]),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Item 4'), findsOneWidget);
      expect(tester.getTopLeft(find.text('After')).dy, greaterThan(tester.getBottomLeft(find.text('Item 4')).dy));
    });

    Screen0 under(double tall) => screen(
      '/',
      () => Page(title: 'Short', [
        Styled(
          style: Style(minHeight: tall),
          child: const Text('Tall'),
        ),
        ListOf(items(30), (String s) => Tile(s)),
      ]),
    );

    testWidgets('with room for it, the list scrolls and the rest stays', (WidgetTester tester) async {
      await pumpAt(tester, 390, under(200));
      expect(tester.takeException(), isNull);
      expect(find.text('Item 29'), findsNothing);
      final double top = tester.getTopLeft(find.text('Tall')).dy;
      await tester.drag(find.text('Tall'), const Offset(0, -300));
      await tester.pump();
      expect(tester.getTopLeft(find.text('Tall')).dy, top);
    });

    testWidgets('on a screen too short to leave it room, the page scrolls as one', (WidgetTester tester) async {
      await pumpAt(tester, 390, under(620));
      // Nothing overflows, every row is there, and the whole page moves.
      expect(tester.takeException(), isNull);
      expect(find.text('Item 29'), findsOneWidget);
      final double top = tester.getTopLeft(find.text('Tall')).dy;
      await tester.drag(find.text('Tall'), const Offset(0, -300));
      await tester.pump();
      expect(tester.getTopLeft(find.text('Tall')).dy, lessThan(top - 200));
      expect(tester.takeException(), isNull);
    });

    testWidgets('as tall as its rows, its end is reached when the last row comes into sight', (
      WidgetTester tester,
    ) async {
      int reached = 0;
      await pumpAt(
        tester,
        390,
        screen(
          '/',
          () => Page(title: 'End', [
            Box([ListOf(items(60), (String s) => Tile(s), onEndReached: () => reached++)]),
          ]),
        ),
      );
      await tester.pump();
      // Every row is built, and the last is far below: not reached yet.
      expect(find.text('Item 59'), findsOneWidget);
      expect(reached, 0);
      final ScrollableState page = tester.state<ScrollableState>(find.byType(Scrollable).first);
      page.position.jumpTo(page.position.maxScrollExtent);
      await tester.pump();
      await tester.pump();
      expect(reached, 1);
    });
  });

  group('a motion that follows', () {
    double opacityOf(WidgetTester tester, String text) =>
        tester.widget<Opacity>(find.ancestor(of: find.text(text), matching: find.byType(Opacity)).first).opacity;

    testWidgets('a number: it stands where it is told', (WidgetTester tester) async {
      await pumpAt(
        tester,
        390,
        screen(
          '/',
          () => const Page(title: 'Led', [
            Motion(steps: [Pose.rest, Pose(opacity: 0)], at: 0.25, child: Text('Led')),
          ]),
        ),
      );
      expect(opacityOf(tester, 'Led'), closeTo(0.75, 0.001));
    });

    testWidgets('how far the page is scrolled', (WidgetTester tester) async {
      await pumpAt(
        tester,
        390,
        screen(
          '/',
          () => Page(title: 'Scrolled', [
            const Motion(steps: [Pose.rest, Pose(opacity: 0)], follow: Follow.scroll(over: 200), child: Text('Hero')),
            for (int i = 0; i < 40; i++) Text('Line $i'),
          ]),
        ),
      );
      await tester.pump();
      expect(opacityOf(tester, 'Hero'), 1);
      final ScrollableState page = tester.state<ScrollableState>(find.byType(Scrollable).first);
      page.position.jumpTo(100);
      await tester.pump();
      expect(opacityOf(tester, 'Hero'), closeTo(0.5, 0.001));
      page.position.jumpTo(400);
      await tester.pump();
      expect(opacityOf(tester, 'Hero'), 0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('its own way into sight', (WidgetTester tester) async {
      await pumpAt(
        tester,
        390,
        screen(
          '/',
          () => Page(title: 'Entering', [
            for (int i = 0; i < 30; i++) Text('Line $i'),
            const Motion(from: Pose(opacity: 0), follow: Follow.entering(), child: Text('Late')),
          ]),
        ),
      );
      await tester.pump();
      await tester.pump();
      // Below the foot of the screen: in its first pose.
      expect(opacityOf(tester, 'Late'), 0);
      final ScrollableState page = tester.state<ScrollableState>(find.byType(Scrollable).first);
      page.position.jumpTo(page.position.maxScrollExtent);
      await tester.pump();
      await tester.pump();
      expect(opacityOf(tester, 'Late'), 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a bar above a list that fills the page follows the list', (WidgetTester tester) async {
      await pumpAt(
        tester,
        390,
        screen(
          '/',
          () => Page(
            title: 'Bar',
            actions: const [Motion(from: Pose(opacity: 0), follow: Follow.scroll(over: 200), child: Text('Top'))],
            [
              const Motion(steps: [Pose.rest, Pose(opacity: 0)], follow: Follow.scroll(over: 200), child: Text('Bar')),
              ListOf([for (int i = 0; i < 60; i++) 'Item $i'], (String s) => Tile(s)),
            ],
          ),
        ),
      );
      await tester.pump();
      expect(opacityOf(tester, 'Bar'), 1);
      expect(opacityOf(tester, 'Top'), 0);
      // The list is the second scroll: the page's own stands still around it.
      final ScrollableState list = tester.state<ScrollableState>(find.byType(Scrollable).at(1));
      list.position.jumpTo(100);
      await tester.pump();
      expect(opacityOf(tester, 'Bar'), closeTo(0.5, 0.001));
      // An action beside the title follows it too.
      expect(opacityOf(tester, 'Top'), closeTo(0.5, 0.001));
      list.position.jumpTo(500);
      await tester.pump();
      expect(opacityOf(tester, 'Bar'), 0);
      expect(opacityOf(tester, 'Top'), 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a number eases as an Ease says', (WidgetTester tester) async {
      final Cell<double> level = state(0);
      await pumpAt(
        tester,
        390,
        screen(
          '/',
          () => Page(title: 'Eased', [
            Animated(
              value: level(),
              duration: const Duration(milliseconds: 200),
              ease: Ease.steady,
              builder: (double shown) => Text('at ${shown.toStringAsFixed(2)}'),
            ),
          ]),
        ),
      );
      level.set(1);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('at 0.50'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('at 1.00'), findsOneWidget);
    });

    testWidgets('with no scroll around it, what follows its way into sight is there', (WidgetTester tester) async {
      await pumpAt(
        tester,
        390,
        screen(
          '/',
          () => Page(title: 'Still', [
            ListOf(const ['One'], (String s) => Tile(s)),
            const Motion(from: Pose(opacity: 0), follow: Follow.entering(), child: Text('Here')),
          ]),
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(opacityOf(tester, 'Here'), 1);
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
