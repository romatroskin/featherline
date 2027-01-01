import 'package:featherline/featherline.dart';
import 'package:flutter/widgets.dart' as fl;
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> open(WidgetTester tester, Widget Function() body, {Tokens light = Tokens.light}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 700);
    addTearDown(tester.view.reset);
    final home = screen('/', () => Page(title: 'Design', [body()]));
    await tester.pumpWidget(App(home: home, light: light));
    await tester.pump(const Duration(milliseconds: 400));
  }

  fl.AnimatedContainer containerOf(WidgetTester tester, Finder inside) => tester.widget<fl.AnimatedContainer>(
    find.descendant(of: inside, matching: find.byType(fl.AnimatedContainer)).first,
  );

  fl.BoxDecoration boxOf(WidgetTester tester, Finder inside) =>
      containerOf(tester, inside).decoration! as fl.BoxDecoration;

  group('measures', () {
    testWidgets('padding for each side on its own', (WidgetTester tester) async {
      await open(
        tester,
        () => const Box([Text('In')], style: Style(pad: Edges(left: 12, top: 6, right: 3, bottom: 10))),
      );
      expect(containerOf(tester, find.byType(Box)).padding, const fl.EdgeInsets.fromLTRB(12, 6, 3, 10));
      expect(const Edges.symmetric(x: 20, y: 6), const Edges(left: 20, top: 6, right: 20, bottom: 6));
      expect(const Edges.all(4).insets, const fl.EdgeInsets.all(4));
    });

    testWidgets('an exact size, a widest, and a shape', (WidgetTester tester) async {
      await open(
        tester,
        () => const Row([
          Box([], style: Style(width: 80, height: 50)),
          Box([], style: Style(width: 60, aspect: 2)),
          Box([Text('A long line of words that would run on')], style: Style(maxWidth: 100)),
        ]),
      );
      expect(tester.getSize(find.byType(Box).at(0)), const Size(80, 50));
      expect(tester.getSize(find.byType(Box).at(1)), const Size(60, 30));
      expect(tester.getSize(find.byType(Box).at(2)).width, 100);
    });
  });

  group('decoration', () {
    testWidgets('a gradient runs the way it is told, with its colours where they are put', (WidgetTester tester) async {
      await open(
        tester,
        () => const Column([
          Box([], style: Style(gradient: [.primary, .surface])),
          Box(
            [],
            style: Style(gradient: [.primary, .surface, .text], gradientAngle: 180, gradientStops: [0, 0.2, 1]),
          ),
          Box([], style: Style(gradient: [.primary, .surface], gradientAngle: 90)),
        ]),
      );
      final plain = boxOf(tester, find.byType(Box).at(0)).gradient! as fl.LinearGradient;
      expect((plain.begin, plain.end, plain.stops), (fl.Alignment.topLeft, fl.Alignment.bottomRight, null));
      final down = boxOf(tester, find.byType(Box).at(1)).gradient! as fl.LinearGradient;
      expect((down.begin as fl.Alignment).y, closeTo(-1, 0.001));
      expect((down.end as fl.Alignment).y, closeTo(1, 0.001));
      expect((down.end as fl.Alignment).x, closeTo(0, 0.001));
      expect(down.stops, <double>[0, 0.2, 1]);
      final across = boxOf(tester, find.byType(Box).at(2)).gradient! as fl.LinearGradient;
      expect((across.begin as fl.Alignment).x, closeTo(-1, 0.001));
      expect((across.end as fl.Alignment).x, closeTo(1, 0.001));
    });

    testWidgets('a round gradient goes outward from the middle', (WidgetTester tester) async {
      await open(
        tester,
        () => const Column([
          Box(
            [],
            style: Style(gradient: [.primary, .surface], gradientRound: true, gradientStops: [0.2, 1]),
          ),
        ]),
      );
      final round = boxOf(tester, find.byType(Box).at(0)).gradient! as fl.RadialGradient;
      expect((round.center, round.radius), (fl.Alignment.center, 0.5));
      expect(round.stops, <double>[0.2, 1]);
      expect(round.colors, hasLength(2));
    });

    testWidgets('a shadow has its colour and falls where it is told', (WidgetTester tester) async {
      await open(
        tester,
        () => const Column([
          Box([], style: Style(shadow: 8)),
          Box([], style: Style(shadow: 8, shadowTint: .primary, shadowX: 3, shadowY: 0)),
        ]),
      );
      final fl.BoxShadow soft = boxOf(tester, find.byType(Box).first).boxShadow!.single;
      expect((soft.color, soft.blurRadius, soft.offset), (const Color(0x29000000), 16, const Offset(0, 4)));
      final fl.BoxShadow told = boxOf(tester, find.byType(Box).last).boxShadow!.single;
      expect((told.color, told.offset), (Tokens.light.primary, const Offset(3, 0)));
    });

    testWidgets('several shadows, each where it is told, and those inside the box drawn in it', (
      WidgetTester tester,
    ) async {
      await open(
        tester,
        () => const Column([
          Box(
            [Text('Layered')],
            style: Style(
              radius: 12,
              shadows: [
                Shade(2, y: 1),
                Shade(24, y: 12, spread: 2, tint: .primary),
                Shade(4, y: 2, inner: true),
              ],
            ),
          ),
          Box([Text('None')], style: Style(shadow: 8, shadows: [])),
          Box([Text('Plain')], style: Style(shadow: 8)),
        ]),
      );
      // The ones outside are the decoration's; the one inside is not.
      final List<fl.BoxShadow> outside = boxOf(tester, find.byType(Box).at(0)).boxShadow!;
      expect(outside, hasLength(2));
      expect(
        (outside[0].blurRadius, outside[0].offset, outside[0].color),
        (2, const Offset(0, 1), const Color(0x29000000)),
      );
      expect(
        (outside[1].blurRadius, outside[1].spreadRadius, outside[1].offset, outside[1].color),
        (24, 2, const Offset(0, 12), Tokens.light.primary),
      );
      // It is painted inside the box, behind the words.
      final Finder inside = find.ancestor(of: find.text('Layered'), matching: find.byType(fl.CustomPaint));
      expect(
        tester
            .widgetList<fl.CustomPaint>(inside)
            .where((fl.CustomPaint p) => '${p.painter.runtimeType}' == '_InnerShades'),
        hasLength(1),
      );
      expect(
        tester
            .widgetList<fl.CustomPaint>(find.ancestor(of: find.text('Plain'), matching: find.byType(fl.CustomPaint)))
            .where((fl.CustomPaint p) => '${p.painter.runtimeType}' == '_InnerShades'),
        isEmpty,
      );
      // An empty list is no shadow, whatever `shadow` says.
      expect(boxOf(tester, find.byType(Box).at(1)).boxShadow, isEmpty);
      expect(tester.takeException(), isNull);
      expect(const Shade(4, y: 2), const Shade(4, y: 2));
      expect(const Shade(4, y: 2) == const Shade(4, y: 2, inner: true), isFalse);
    });

    testWidgets('a border on some sides only', (WidgetTester tester) async {
      await open(
        tester,
        () => const Box(
          [],
          style: Style(border: .border, borderEdges: Edges(top: 1, bottom: 3)),
        ),
      );
      final border = boxOf(tester, find.byType(Box)).border! as fl.Border;
      expect((border.top.width, border.bottom.width), (1, 3));
      expect((border.left, border.right), (fl.BorderSide.none, fl.BorderSide.none));
      expect(border.top.color, Tokens.light.border);
    });

    testWidgets('a colour of the app\'s own follows light and dark', (WidgetTester tester) async {
      const Tint accent = Tint.pair(Color(0xFF7A3EF0), Color(0xFFC9B2FF));
      expect(accent.of(Tokens.light), const Color(0xFF7A3EF0));
      expect(accent.of(Tokens.dark), const Color(0xFFC9B2FF));
      expect((Tokens.light.isDark, Tokens.dark.isDark), (false, true));
      await open(
        tester,
        () => const Box([], style: Style(fill: accent)),
        light: Tokens.dark,
      );
      expect(boxOf(tester, find.byType(Box)).color, const Color(0xFFC9B2FF));
    });
  });

  group('one way of drawing', () {
    testWidgets('a row takes a gradient, corners and a shadow of its own', (WidgetTester tester) async {
      await open(
        tester,
        () => const Tile(
          'Card',
          style: Style(
            gradient: [.primary, .surface],
            corners: Corners.top(20),
            padX: .md,
            shadow: 4,
            shadowTint: .primary,
          ),
        ),
      );
      final decoration =
          tester
                  .widget<fl.DecoratedBox>(
                    find.descendant(of: find.byType(Tile), matching: find.byType(fl.DecoratedBox)).first,
                  )
                  .decoration
              as fl.BoxDecoration;
      expect(decoration.gradient, isNotNull);
      expect(decoration.borderRadius, const Corners.top(20).borderRadius);
      expect(decoration.boxShadow!.single.color, Tokens.light.primary);
    });

    testWidgets('a row, a tick box and a switch turn and blur like anything else', (WidgetTester tester) async {
      await open(
        tester,
        () => Column([
          const Tile('Glass', style: Style(fill: Tint.color(Color(0x40FFFFFF)), blur: 8)),
          Check(true, label: 'Tilted', onChanged: (_) {}, style: const Style(rotate: 10)),
          Switch(true, label: 'Big', onChanged: (_) {}, style: const Style(scale: 1.2)),
        ]),
      );
      expect(find.descendant(of: find.byType(Tile), matching: find.byType(fl.BackdropFilter)), findsOneWidget);
      expect(containerOf(tester, find.byType(Check)).transform, isNot(fl.Matrix4.identity()));
      expect(containerOf(tester, find.byType(Switch)).transform!.entry(0, 0), closeTo(1.2, 0.001));
    });

    testWidgets('a row with nothing said is still drawn with nothing round it', (WidgetTester tester) async {
      await open(tester, () => const Tile('Plain'));
      expect(find.descendant(of: find.byType(Tile), matching: find.byType(fl.DecoratedBox)), findsNothing);
    });
  });

  group('text', () {
    fl.Text drawn(WidgetTester tester, String words) => tester.widget<fl.Text>(find.text(words));

    testWidgets('a look of the app\'s own lies over the kind', (WidgetTester tester) async {
      const TextLook display = TextLook(size: 44, weight: FontWeight.w800, spacing: -1, height: 1.05, ink: .primary);
      await open(
        tester,
        () => const Column([
          Text('Fly further', look: display),
          Text('quiet', look: TextLook(italic: true, underline: true)),
          Text('eyebrow', look: TextLook(uppercase: true, spacing: 1.2), align: TextAlign.center),
        ]),
      );
      final fl.TextStyle big = drawn(tester, 'Fly further').style!;
      expect((big.fontSize, big.fontWeight, big.letterSpacing, big.height), (44, FontWeight.w800, -1, 1.05));
      expect(big.color, Tokens.light.primary);
      final fl.TextStyle quiet = drawn(tester, 'quiet').style!;
      expect(
        (quiet.fontStyle, quiet.decoration, quiet.fontSize),
        (fl.FontStyle.italic, fl.TextDecoration.underline, 16),
      );
      expect(drawn(tester, 'EYEBROW').textAlign, TextAlign.center);
    });

    testWidgets('the theme gives each kind its look, and one text can still differ', (WidgetTester tester) async {
      await open(
        tester,
        () => const Column([
          Text('Title', kind: .title),
          Text('Other', kind: .title, look: TextLook(size: 40)),
          Text('label', kind: .caption),
          Text('Body'),
        ]),
        light: Tokens.light.copyWith(
          texts: const Texts(
            title: TextLook(size: 34, weight: FontWeight.w800, spacing: -0.5),
            caption: TextLook(uppercase: true, font: 'Mono'),
          ),
        ),
      );
      final fl.TextStyle title = drawn(tester, 'Title').style!;
      expect((title.fontSize, title.fontWeight, title.letterSpacing), (34, FontWeight.w800, -0.5));
      final fl.TextStyle other = drawn(tester, 'Other').style!;
      expect((other.fontSize, other.fontWeight), (40, FontWeight.w800));
      expect(drawn(tester, 'LABEL').style!.fontFamily, 'Mono');
      expect(drawn(tester, 'Body').style!.fontSize, 16);
    });

    test('a look laid over another keeps what the one on top does not say', () {
      const TextLook under = TextLook(size: 20, weight: FontWeight.w600, ink: .muted);
      final TextLook merged = under.merge(const TextLook(size: 24, italic: true));
      expect((merged.size, merged.weight, merged.ink, merged.italic), (24, FontWeight.w600, Tint.muted, true));
    });
  });
}
