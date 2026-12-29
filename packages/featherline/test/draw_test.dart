import 'package:featherline/featherline.dart';
import 'package:flutter/semantics.dart' show SemanticsNode;
import 'package:flutter/widgets.dart' as fl;
import 'package:flutter_test/flutter_test.dart';

Future<void> show(WidgetTester tester, Widget child, {Tokens tokens = Tokens.light}) async {
  await tester.pumpWidget(
    Preview(
      tokens: tokens,
      child: fl.Align(alignment: fl.Alignment.topLeft, child: child),
    ),
  );
  await tester.pump();
}

void main() {
  group('Draw', () {
    testWidgets('draws in a box of the size asked for, with the theme\'s colours', (WidgetTester tester) async {
      final sizes = <Size>[];
      // A paint keeps its colour in its own form, so colours are compared
      // as numbers.
      final primaries = <int>[];
      Widget drawing() => Draw(width: 48, height: 32, label: 'Half full', (Canvas canvas, Size size, Paints paints) {
        sizes.add(size);
        primaries.add(paints.fill(.primary).color.toARGB32());
        canvas.drawRect(Offset.zero & size, paints.fill(.surface));
        canvas.drawLine(Offset.zero, Offset(size.width, size.height), paints.stroke(.border, width: 3));
      });

      await show(tester, drawing());
      expect(tester.getSize(find.byType(Draw)), const Size(48, 32));
      expect(sizes.last, const Size(48, 32));
      expect(primaries.last, Tokens.light.primary.toARGB32());

      // The same drawing under another theme is made again in its colours.
      await show(tester, drawing(), tokens: Tokens.dark);
      expect(primaries.last, Tokens.dark.primary.toARGB32());
    });

    test('paints stand for the theme\'s colours', () {
      const paints = Paints(Tokens.light);
      expect(paints.color(.danger), Tokens.light.danger);
      expect(paints.color(.none), const Color(0x00000000));
      expect(paints.color(const Tint.color(Color(0xFF123456))), const Color(0xFF123456));
      final Paint line = paints.stroke(.text, width: 5, round: false);
      expect(line.strokeWidth, 5);
      expect(line.style, fl.PaintingStyle.stroke);
      expect(line.strokeCap, fl.StrokeCap.butt);
      expect(paints.fill(.primary).style, fl.PaintingStyle.fill);
    });

    testWidgets('says its label to screen readers, or is skipped as decoration', (WidgetTester tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await show(
        tester,
        Row([
          Draw(width: 20, height: 20, label: 'Half full', (_, _, _) {}),
          Draw(width: 20, height: 20, label: null, (_, _, _) {}),
        ]),
      );
      expect(tester.getSemantics(find.bySemanticsLabel('Half full')), isSemantics(isImage: true));
      expect(find.semantics.byPredicate((SemanticsNode node) => node.label.isNotEmpty), findsOne);
      handle.dispose();
    });
  });

  group('Ring', () {
    testWidgets('is a square of the size asked for and says how far along it is', (WidgetTester tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await show(tester, const Row([Ring(0.4, label: 'Roasting'), Ring(1.7, label: 'Cooling', size: 96)]));
      expect(tester.getSize(find.byType(Ring).first), const Size(48, 48));
      expect(tester.getSize(find.byType(Ring).last), const Size(96, 96));
      expect(tester.getSemantics(find.bySemanticsLabel('Roasting')).value, '40%');
      expect(tester.getSemantics(find.bySemanticsLabel('Cooling')).value, '100%');
      handle.dispose();
    });

    testWidgets('shows what it is given in its middle, small enough to fit', (WidgetTester tester) async {
      await show(tester, const Ring(0.4, label: 'Roasting', size: 64, child: Text('40%')));
      final fl.Rect ring = tester.getRect(find.byType(Ring));
      final fl.Rect words = tester.getRect(find.text('40%'));
      expect(words.center.dx, closeTo(ring.center.dx, 1));
      expect(words.center.dy, closeTo(ring.center.dy, 1));
      expect(words.width, lessThan(64));
      expect(tester.takeException(), isNull);
    });

    testWidgets('with no amount it goes round and says no percentage', (WidgetTester tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await show(tester, const Ring(null, label: 'Uploading'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.getSemantics(find.bySemanticsLabel('Uploading')).value, '');
      expect(tester.takeException(), isNull);
      handle.dispose();
    });

    testWidgets('eases to a new amount', (WidgetTester tester) async {
      final Cell<double> done = state(0.0);
      await show(tester, Watch(() => Ring(done(), label: 'Roasting')));
      done.set(1);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
    });
  });
}
