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

    testWidgets('where the screen folds across, and there is a height to fill, one is above the fold and one below', (
      WidgetTester tester,
    ) async {
      tester.view.displayFeatures = <DisplayFeature>[
        const DisplayFeature(
          bounds: Rect.fromLTWH(0, 400, 700, 0),
          type: DisplayFeatureType.fold,
          state: DisplayFeatureState.postureHalfOpened,
        ),
      ];
      final Screen0 home = screen(
        '/p/across',
        () => Page(title: 'Film', fullWidth: true, [
          SizedBox(
            height: 600,
            child: Panes(
              start: () => const ColoredBox(
                color: Color(0xFF112233),
                child: Center(child: Text('the film')),
              ),
              end: () => const ColoredBox(
                color: Color(0xFF332211),
                child: Center(child: Text('the controls')),
              ),
            ),
          ),
        ]),
      );
      await pumpAt(tester, 700, home);
      // One more frame: the panes learn where on the screen they are.
      await tester.pump();
      final Rect film = tester.getRect(find.byType(ColoredBox).first);
      final Rect controls = tester.getRect(find.byType(ColoredBox).last);
      expect(film.bottom, closeTo(400, 0.5));
      expect(controls.top, closeTo(400, 0.5));
      expect(film.top, lessThan(400));
      expect(find.text('the film'), findsOneWidget);
      expect(find.text('the controls'), findsOneWidget);
    });

    testWidgets('a dialog on a screen parted by a hinge is on one side of it', (WidgetTester tester) async {
      tester.view.displayFeatures = <DisplayFeature>[
        const DisplayFeature(
          bounds: Rect.fromLTWH(480, 0, 40, 800),
          type: DisplayFeatureType.hinge,
          state: DisplayFeatureState.unknown,
        ),
      ];
      final Screen0 home = screen(
        '/p/dialog',
        () => Page(title: 'Orders', [Button('Ask', onTap: () => confirm('Send the order now?'))]),
      );
      await pumpAt(tester, 1000, home);
      await tester.tap(find.text('Ask'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      final Rect words = tester.getRect(find.text('Send the order now?'));
      expect(words.right <= 480 || words.left >= 520, isTrue, reason: 'The dialog lies at $words, across the hinge');
    });

    test('a fold says which way it runs, and a flat one is no fold', () {
      const Size screen = Size(700, 800);
      DisplayFeature feature(Rect bounds, DisplayFeatureType type, DisplayFeatureState state) =>
          DisplayFeature(bounds: bounds, type: type, state: state);
      final Fold? across = Fold.from([
        feature(const Rect.fromLTWH(0, 400, 700, 0), DisplayFeatureType.fold, DisplayFeatureState.postureHalfOpened),
      ], screen);
      expect(across?.way, FoldWay.across);
      expect(across?.isHinge, isFalse);
      final Fold? down = Fold.from([
        feature(const Rect.fromLTWH(336, 0, 28, 800), DisplayFeatureType.hinge, DisplayFeatureState.unknown),
      ], screen);
      expect(down?.way, FoldWay.down);
      expect(down?.isHinge, isTrue);
      expect(
        Fold.from([
          feature(const Rect.fromLTWH(350, 0, 0, 800), DisplayFeatureType.fold, DisplayFeatureState.postureFlat),
        ], screen),
        isNull,
      );
      // One made for the tools is read back as the same fold.
      final Fold made = Fold.middle(FoldWay.down, screen, width: 28);
      expect(made.bounds, const Rect.fromLTWH(336, 0, 28, 800));
      expect(Fold.from([made.feature], screen)?.bounds, made.bounds);
      expect(Fold.from([Fold.middle(FoldWay.across, screen).feature], screen)?.way, FoldWay.across);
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
