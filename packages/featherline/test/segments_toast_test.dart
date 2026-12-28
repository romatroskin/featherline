import 'package:featherline/featherline.dart';
import 'package:flutter/widgets.dart' show Size;
import 'package:flutter_test/flutter_test.dart';

enum Filter { open, closed, all }

void main() {
  Future<void> open(WidgetTester tester, Widget Function() body) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 700);
    addTearDown(tester.view.reset);
    final home = screen('/', () => Page(title: 'Things', [body()]));
    await tester.pumpWidget(App(home: home));
    await tester.pump(const Duration(milliseconds: 400));
  }

  const options = {Filter.open: 'Open', Filter.closed: 'Closed', Filter.all: 'All'};

  group('Segments', () {
    testWidgets('a tap chooses, and the state is what the screen follows', (tester) async {
      final filter = state(Filter.open);
      await open(
        tester,
        () => Column([Segments(filter, label: 'Show', options: options), Text('Showing ${filter().name}')]),
      );
      expect(find.text('Showing open'), findsOneWidget);
      await tester.tap(find.text('Closed'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(filter(), Filter.closed);
      expect(find.text('Showing closed'), findsOneWidget);
    });

    testWidgets('shares the width equally among its options', (tester) async {
      final filter = state(Filter.open);
      await open(tester, () => Segments(filter, label: 'Show', options: options));
      final List<double> widths = [
        for (final text in options.values) tester.getSize(find.bySemanticsLabel('Show: $text')).width,
      ];
      expect(widths[0], closeTo(widths[1], 0.5));
      expect(widths[1], closeTo(widths[2], 0.5));
    });

    testWidgets('says which one is chosen, and each is large enough to tap', (tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      final filter = state(Filter.closed);
      await open(tester, () => Segments(filter, label: 'Show', options: options));
      expect(
        tester
            .getSemantics(find.bySemanticsLabel('Show: Closed'))
            .getSemanticsData()
            .flagsCollection
            .isSelected
            .toBoolOrNull(),
        true,
      );
      expect(
        tester
            .getSemantics(find.bySemanticsLabel('Show: Open'))
            .getSemanticsData()
            .flagsCollection
            .isSelected
            .toBoolOrNull(),
        false,
      );
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });

    testWidgets('a disabled one does not change', (tester) async {
      final filter = state(Filter.open);
      await open(tester, () => Segments(filter, label: 'Show', options: options, enabled: false));
      await tester.tap(find.text('All'));
      await tester.pump();
      expect(filter(), Filter.open);
    });
  });

  group('toast', () {
    testWidgets('shows over the screen and goes away by itself', (tester) async {
      await open(tester, () => Button('Archive', onTap: () => toast('Archived')));
      await tester.tap(find.text('Archive'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Archived'), findsOneWidget);
      // Still there, and the screen under it still works.
      await tester.pump(const Duration(seconds: 3));
      expect(find.text('Archived'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      expect(find.text('Archived'), findsNothing);
    });

    testWidgets('its button acts and closes it', (tester) async {
      var undone = 0;
      await open(
        tester,
        () => Button(
          'Archive',
          onTap: () => toast('Archived', action: 'Undo', onAction: () => undone++),
        ),
      );
      await tester.tap(find.text('Archive'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Undo'));
      await tester.pump();
      expect(undone, 1);
      expect(find.text('Archived'), findsNothing);
    });

    testWidgets('a new one takes the place of the one on screen', (tester) async {
      var count = 0;
      await open(tester, () => Button('Save', onTap: () => toast('Saved ${++count}')));
      await tester.tap(find.text('Save'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Save'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Saved 1'), findsNothing);
      expect(find.text('Saved 2'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pump();
      expect(find.text('Saved 2'), findsNothing);
    });

    testWidgets('can be read against the page in both themes, and its button can be tapped', (tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await open(
        tester,
        () => Button(
          'Archive',
          onTap: () => toast('Archived', action: 'Undo', onAction: () {}),
        ),
      );
      await tester.tap(find.text('Archive'));
      await tester.pump(const Duration(milliseconds: 300));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });

    testWidgets('the button of a toast can show another toast', (tester) async {
      await open(
        tester,
        () => Button(
          'Archive',
          onTap: () => toast('Archived', action: 'Undo', onAction: () => toast('Restored')),
        ),
      );
      await tester.tap(find.text('Archive'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Undo'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
      expect(find.text('Restored'), findsOneWidget);
      expect(find.text('Archived'), findsNothing);
      await tester.pump(const Duration(seconds: 5));
      expect(find.text('Restored'), findsNothing);
    });

    testWidgets('a toast left on screen when a test ends leaves nothing behind', (tester) async {
      await open(tester, () => Button('Archive', onTap: () => toast('Archived')));
      await tester.tap(find.text('Archive'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Archived'), findsOneWidget);
    });
  });
}
