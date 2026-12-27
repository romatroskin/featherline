import 'package:featherline/featherline.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show Offset, Size, TextDirection, Directionality;
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> open(WidgetTester tester, Widget Function() body) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 700);
    addTearDown(tester.view.reset);
    final home = screen('/', () => Page(title: 'Range', [body()]));
    await tester.pumpWidget(App(home: home));
    await tester.pump(const Duration(milliseconds: 400));
  }

  group('Slider', () {
    testWidgets('shows the value beside the label, as a percentage unless told otherwise', (tester) async {
      final volume = state(0.5);
      final size = state(16.0);
      await open(
        tester,
        () => Column([
          Slider(volume, label: 'Volume'),
          Slider(size, label: 'Text size', min: 12, max: 32, step: 2, format: (v) => '${v.round()} pt'),
        ]),
      );
      expect(find.text('Volume'), findsOneWidget);
      expect(find.text('50%'), findsOneWidget);
      expect(find.text('16 pt'), findsOneWidget);
    });

    testWidgets('a tap on the track moves the knob there', (tester) async {
      final volume = state(0.0);
      await open(tester, () => Slider(volume, label: 'Volume'));
      final Rect track = tester.getRect(find.byType(Slider));
      await tester.tapAt(Offset(track.right - 2, track.bottom - 24));
      await tester.pump(const Duration(milliseconds: 400));
      expect(volume(), 1);
      await tester.tapAt(Offset(track.center.dx, track.bottom - 24));
      await tester.pump(const Duration(milliseconds: 400));
      expect(volume(), closeTo(0.5, 0.02));
      expect(find.text('50%'), findsOneWidget);
    });

    testWidgets('dragging follows the finger and keeps to the steps', (tester) async {
      final size = state(12.0);
      await open(tester, () => Slider(size, label: 'Text size', min: 12, max: 32, step: 2));
      final Rect track = tester.getRect(find.byType(Slider));
      final TestGesture finger = await tester.startGesture(Offset(track.left + 12, track.bottom - 24));
      await finger.moveBy(Offset(track.width * 0.37, 0));
      await tester.pump();
      expect(size() % 2, 0);
      expect(size(), inInclusiveRange(18, 20));
      await finger.moveBy(Offset(track.width, 0));
      await tester.pump();
      expect(size(), 32);
      await finger.up();
    });

    testWidgets('the arrow keys move it one step', (tester) async {
      final size = state(16.0);
      await open(tester, () => Slider(size, label: 'Text size', min: 12, max: 32, step: 2));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(size(), 18);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump();
      expect(size(), 14);
    });

    testWidgets('follows its state when the state changes elsewhere', (tester) async {
      final volume = state(0.25);
      await open(tester, () => Slider(volume, label: 'Volume'));
      expect(find.text('25%'), findsOneWidget);
      volume.set(0.75);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('75%'), findsOneWidget);
    });

    testWidgets('a disabled slider does not move', (tester) async {
      final volume = state(0.5);
      await open(tester, () => Slider(volume, label: 'Volume', enabled: false));
      final Rect track = tester.getRect(find.byType(Slider));
      await tester.tapAt(Offset(track.right - 2, track.bottom - 24));
      await tester.pump();
      expect(volume(), 0.5);
    });

    testWidgets('is announced as a slider that can be raised and lowered, except at its ends', (tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      final volume = state(0.5);
      await open(tester, () => Slider(volume, label: 'Volume'));
      SemanticsNode node() => tester.getSemantics(find.bySemanticsLabel('Volume'));
      expect(node().value, '50%');
      expect(node().getSemanticsData().hasAction(SemanticsAction.increase), true);
      expect(node().getSemanticsData().hasAction(SemanticsAction.decrease), true);

      tester.binding.pipelineOwner.semanticsOwner!.performAction(node().id, SemanticsAction.increase);
      await tester.pump(const Duration(milliseconds: 400));
      expect(volume(), closeTo(0.55, 0.001));

      volume.set(1);
      await tester.pump(const Duration(milliseconds: 400));
      expect(node().getSemanticsData().hasAction(SemanticsAction.increase), false);
      expect(node().getSemanticsData().hasAction(SemanticsAction.decrease), true);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });

    testWidgets('runs from right to left in a right-to-left language', (tester) async {
      final volume = state(0.0);
      await open(
        tester,
        () => Directionality(
          textDirection: TextDirection.rtl,
          child: Slider(volume, label: 'Volume'),
        ),
      );
      final Rect track = tester.getRect(find.byType(Slider));
      await tester.tapAt(Offset(track.left + 2, track.bottom - 24));
      await tester.pump(const Duration(milliseconds: 400));
      expect(volume(), 1);
    });
  });

  group('Stepper', () {
    testWidgets('raises and lowers by one step, and stops at its ends', (tester) async {
      final guests = state(2);
      await open(tester, () => Stepper(guests, label: 'Guests', min: 1, max: 3));
      expect(find.text('Guests'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);

      await tester.tap(find.text('+'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(guests(), 3);
      await tester.tap(find.text('+'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(guests(), 3);

      await tester.tap(find.text('\u2212'));
      await tester.tap(find.text('\u2212'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(guests(), 1);
      await tester.tap(find.text('\u2212'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(guests(), 1);
    });

    testWidgets('takes steps of more than one and does not pass the end', (tester) async {
      final minutes = state(50);
      await open(tester, () => Stepper(minutes, label: 'Minutes', max: 60, step: 15));
      await tester.tap(find.text('+'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(minutes(), 60);
    });

    testWidgets('is announced with its value and can be raised and lowered', (tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      final guests = state(1);
      await open(tester, () => Stepper(guests, label: 'Guests', min: 1, max: 12));
      SemanticsNode node() => tester.getSemantics(find.bySemanticsLabel('Guests'));
      expect(node().value, '1');
      expect(node().getSemanticsData().hasAction(SemanticsAction.increase), true);
      expect(node().getSemanticsData().hasAction(SemanticsAction.decrease), false);
      tester.binding.pipelineOwner.semanticsOwner!.performAction(node().id, SemanticsAction.increase);
      await tester.pump(const Duration(milliseconds: 400));
      expect(guests(), 2);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });
  });
}
