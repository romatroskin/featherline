import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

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

  group('breakpoints', () {
    final Screen0 home = screen(
      '/sizes',
      () => Page(title: 'Sizes', fullWidth: true, [
        Adaptive(
          compact: () => const Text('compact layout'),
          medium: () => const Text('medium layout'),
          expanded: () => const Text('expanded layout'),
        ),
      ]),
    );

    testWidgets('are at 600 and 840 unless the theme says', (WidgetTester tester) async {
      await pumpAt(tester, 560, home);
      expect(find.text('compact layout'), findsOneWidget);
    });

    testWidgets('are where the theme puts them', (WidgetTester tester) async {
      final Tokens narrow = Tokens.light.copyWith(mediumFrom: 500, expandedFrom: 700);
      await pumpAt(tester, 560, home, tokens: narrow);
      expect(find.text('medium layout'), findsOneWidget);
      await pumpAt(tester, 760, home, tokens: narrow);
      expect(find.text('expanded layout'), findsOneWidget);
    });

    test('a size class is told where its edges are', () {
      expect(SizeClass.of(700), SizeClass.medium);
      expect(SizeClass.of(700, expandedFrom: 700), SizeClass.expanded);
      expect(Tokens.light.copyWith(mediumFrom: 720).sizeClass(700), SizeClass.compact);
    });
  });

  group('Panes', () {
    Screen0 panes(String path, {PanesShow show = PanesShow.start}) => screen(
      path,
      () => Page(title: 'Orders', fullWidth: true, [
        Panes(start: () => const Text('the list'), end: () => const Text('the order'), show: show),
      ]),
    );

    testWidgets('on a phone shows the one it is told to', (WidgetTester tester) async {
      await pumpAt(tester, 390, panes('/p/a'));
      expect(find.text('the list'), findsOneWidget);
      expect(find.text('the order'), findsNothing);
    });

    testWidgets('or the other one', (WidgetTester tester) async {
      await pumpAt(tester, 390, panes('/p/b', show: PanesShow.end));
      expect(find.text('the list'), findsNothing);
      expect(find.text('the order'), findsOneWidget);
    });

    testWidgets('with room shows both, the first at the start', (WidgetTester tester) async {
      await pumpAt(tester, 1000, panes('/p/c'));
      expect(find.text('the list'), findsOneWidget);
      expect(find.text('the order'), findsOneWidget);
      final double list = tester.getTopLeft(find.text('the list')).dx;
      final double order = tester.getTopLeft(find.text('the order')).dx;
      expect(list, lessThan(order));
      // The first takes four tenths of the room, less its share of the gap.
      expect(order, closeTo(16 + (968 - 16) * 0.4 + 16, 1));
    });

    testWidgets('where the screen folds, puts one on each side and nothing under the hinge', (
      WidgetTester tester,
    ) async {
      tester.view.displayFeatures = <DisplayFeature>[
        const DisplayFeature(
          bounds: Rect.fromLTWH(480, 0, 40, 800),
          type: DisplayFeatureType.hinge,
          state: DisplayFeatureState.unknown,
        ),
      ];
      await pumpAt(tester, 1000, panes('/p/d'));
      expect(tester.getTopLeft(find.text('the list')).dx, lessThan(480));
      expect(tester.getTopLeft(find.text('the order')).dx, closeTo(520, 0.5));
    });

    testWidgets('a narrow folded phone still shows both, either side of the fold', (WidgetTester tester) async {
      tester.view.displayFeatures = <DisplayFeature>[
        const DisplayFeature(
          bounds: Rect.fromLTWH(350, 0, 0, 800),
          type: DisplayFeatureType.fold,
          state: DisplayFeatureState.postureHalfOpened,
        ),
      ];
      await pumpAt(tester, 700, panes('/p/e'));
      expect(find.text('the list'), findsOneWidget);
      expect(tester.getTopLeft(find.text('the order')).dx, closeTo(350, 0.5));
    });

    test('a fold divides a screen only from top to bottom, with screen on both sides', () {
      const Size screen = Size(1000, 800);
      DisplayFeature feature(Rect bounds, DisplayFeatureType type, DisplayFeatureState state) =>
          DisplayFeature(bounds: bounds, type: type, state: state);
      expect(
        Panes.foldOf([
          feature(const Rect.fromLTWH(480, 0, 40, 800), DisplayFeatureType.hinge, DisplayFeatureState.unknown),
        ], screen),
        (480.0, 520.0),
      );
      // Across the middle, as a laptop: not a left and a right half.
      expect(
        Panes.foldOf([
          feature(const Rect.fromLTWH(0, 400, 1000, 0), DisplayFeatureType.fold, DisplayFeatureState.postureHalfOpened),
        ], screen),
        isNull,
      );
      // Lying flat, a fold divides nothing.
      expect(
        Panes.foldOf([
          feature(const Rect.fromLTWH(500, 0, 0, 800), DisplayFeatureType.fold, DisplayFeatureState.postureFlat),
        ], screen),
        isNull,
      );
      // A camera's cutout is not a fold.
      expect(
        Panes.foldOf([
          feature(const Rect.fromLTWH(480, 0, 40, 30), DisplayFeatureType.cutout, DisplayFeatureState.unknown),
        ], screen),
        isNull,
      );
    });
  });
}
