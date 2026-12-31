import 'package:featherline/featherline.dart';
import 'package:flutter/widgets.dart' as fl;
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> open(WidgetTester tester, Widget Function() body) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 700);
    addTearDown(tester.view.reset);
    final home = screen('/', () => Page(title: 'Motion', [body()]));
    await tester.pumpWidget(App(home: home));
  }

  double opacityOf(WidgetTester tester) => tester
      .widget<fl.Opacity>(find.descendant(of: find.byType(Motion), matching: find.byType(fl.Opacity)).first)
      .opacity;

  fl.Matrix4 matrixOf(WidgetTester tester) => tester
      .widget<fl.Transform>(find.descendant(of: find.byType(Motion), matching: find.byType(fl.Transform)).first)
      .transform;

  group('Motion', () {
    testWidgets('comes in from a pose to rest, and stays', (WidgetTester tester) async {
      await open(
        tester,
        () => const Motion(
          from: Pose(opacity: 0, moveY: 16),
          duration: Duration(milliseconds: 400),
          ease: Ease.steady,
          child: Text('Card'),
        ),
      );
      expect(opacityOf(tester), 0);
      expect(matrixOf(tester).getTranslation().y, 16);
      await tester.pump(const Duration(milliseconds: 200));
      expect(opacityOf(tester), closeTo(0.5, 0.01));
      expect(matrixOf(tester).getTranslation().y, closeTo(8, 0.2));
      await tester.pump(const Duration(milliseconds: 300));
      expect(opacityOf(tester), 1);
      expect(matrixOf(tester), fl.Matrix4.identity());
      await tester.pump(const Duration(seconds: 2));
      expect(opacityOf(tester), 1);
    });

    testWidgets('waits in its first pose for as long as it is told', (WidgetTester tester) async {
      await open(
        tester,
        () => const Motion(
          from: Pose(opacity: 0),
          delay: Duration(milliseconds: 300),
          duration: Duration(milliseconds: 200),
          child: Text('Late'),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));
      expect(opacityOf(tester), 0);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 300));
      expect(opacityOf(tester), 1);
    });

    testWidgets('passes through each step, taking the same time between them', (WidgetTester tester) async {
      await open(
        tester,
        () => const Motion(
          steps: [Pose.rest, Pose(scale: 2), Pose(scale: 2, rotate: 90)],
          duration: Duration(milliseconds: 400),
          ease: Ease.steady,
          child: Text('Steps'),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      // Halfway: at the second pose, twice the size and not yet turned.
      expect(matrixOf(tester).entry(0, 0), closeTo(2, 0.05));
      expect(matrixOf(tester).entry(1, 0), closeTo(0, 0.05));
      await tester.pump(const Duration(milliseconds: 300));
      // At the end: a quarter turn at twice the size.
      expect(matrixOf(tester).entry(1, 0), closeTo(2, 0.001));
    });

    testWidgets('one that repeats goes round, and stops with its screen', (WidgetTester tester) async {
      await open(
        tester,
        () => const Motion(
          steps: [Pose.rest, Pose(opacity: 0), Pose.rest],
          repeat: true,
          duration: Duration(milliseconds: 400),
          ease: Ease.steady,
          child: Text('Pulse'),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(opacityOf(tester), closeTo(0, 0.05));
      await tester.pump(const Duration(milliseconds: 400));
      expect(opacityOf(tester), closeTo(0, 0.05));
      await tester.pump(const Duration(milliseconds: 200));
      expect(opacityOf(tester), closeTo(1, 0.05));
      // Taken off the screen, it leaves nothing running.
      await tester.pumpWidget(const fl.SizedBox());
      expect(tester.takeException(), isNull);
    });

    testWidgets('changes how the child is drawn, and not the room it takes', (WidgetTester tester) async {
      await open(
        tester,
        () => const Row([
          Motion(steps: [Pose(scale: 3, moveX: 40)], child: SizedBox(width: 50, height: 20)),
          SizedBox(width: 10, height: 10),
        ]),
      );
      await tester.pump(const Duration(seconds: 1));
      expect(tester.getSize(find.byType(Motion)), const Size(50, 20));
      expect(matrixOf(tester).entry(0, 0), 3);
    });

    testWidgets('runs again when what it plays for changes', (WidgetTester tester) async {
      final Cell<int> shaken = state(0);
      await open(
        tester,
        () => Motion(
          from: const Pose(moveX: -10),
          duration: const Duration(milliseconds: 200),
          ease: Ease.steady,
          play: shaken(),
          child: const Text('Shake'),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(matrixOf(tester).getTranslation().x, 0);
      shaken.set(1);
      await tester.pump();
      await tester.pump();
      expect(matrixOf(tester).getTranslation().x, closeTo(-10, 0.5));
      await tester.pump(const Duration(milliseconds: 300));
      expect(matrixOf(tester).getTranslation().x, 0);
    });

    testWidgets('with reduced motion the child is simply there', (WidgetTester tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        disableAnimations: true,
      );
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await open(
        tester,
        () => const Motion(from: Pose(opacity: 0, moveY: 16), delay: Duration(seconds: 1), child: Text('Still')),
      );
      expect(opacityOf(tester), 1);
      expect(matrixOf(tester), fl.Matrix4.identity());
    });

    test('a pose between two is each part its share of the way', () {
      expect(Pose.between(const Pose(opacity: 0, moveY: 16), Pose.rest, 0.25), const Pose(opacity: 0.25, moveY: 12));
      expect(const Motion(from: Pose(opacity: 0), child: SizedBox()).poses, const <Pose>[Pose(opacity: 0), Pose.rest]);
    });
  });

  group('Text.rich', () {
    testWidgets('is one run of text whose parts each have their look', (WidgetTester tester) async {
      await open(
        tester,
        () => const Text.rich(
          [
            Span('Fly '),
            Span(
              'further',
              look: TextLook(weight: FontWeight.w800, ink: .primary),
            ),
            Span(' now', look: TextLook(uppercase: true)),
          ],
          kind: .heading,
          align: TextAlign.center,
        ),
      );
      await tester.pump();
      expect(find.text('Fly further NOW', findRichText: true), findsOneWidget);
      final fl.Text drawn = tester.widget<fl.Text>(
        find.byWidgetPredicate((fl.Widget one) => one is fl.Text && one.textSpan != null),
      );
      expect(drawn.style!.fontSize, 20);
      expect(drawn.textAlign, TextAlign.center);
      final List<fl.InlineSpan> parts = (drawn.textSpan! as fl.TextSpan).children!;
      expect(parts[0].style, isNull);
      expect((parts[1].style!.fontWeight, parts[1].style!.color), (FontWeight.w800, Tokens.light.primary));
    });
  });
}
