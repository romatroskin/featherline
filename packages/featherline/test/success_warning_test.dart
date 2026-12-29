import 'package:featherline/featherline.dart';
import 'package:featherline/src/core/brand.dart';
import 'package:flutter/widgets.dart' as fl;
import 'package:flutter_test/flutter_test.dart';

double onPage(Color colour, Tokens theme) => contrastRatio(colour.toARGB32(), theme.background.toARGB32());

void main() {
  test('a theme that names neither gets a green and an amber that read on its page', () {
    final List<Tokens> themes = <Tokens>[
      Tokens.light,
      Tokens.dark,
      for (final int brand in <int>[0xFF7A3EF0, 0xFFFFE600, 0xFF000000, 0xFFFFFFFF, 0xFF00A86B]) ...<Tokens>[
        Tokens.from(Color(brand)),
        Tokens.from(Color(brand), dark: true),
      ],
    ];
    for (final Tokens theme in themes) {
      expect(onPage(theme.success, theme), greaterThanOrEqualTo(minimumTextContrast));
      expect(onPage(theme.warning, theme), greaterThanOrEqualTo(minimumTextContrast));
      expect(theme.contrastProblems(), isEmpty);
    }
    // Dark ones on a light page, light ones on a dark page.
    expect(Tokens.light.success, isNot(Tokens.dark.success));
    expect(Tokens.light.warning, isNot(Tokens.dark.warning));
  });

  test('a theme from a brand has the ones Preen shows for it', () {
    for (final int brand in <int>[0xFF7A3EF0, 0xFFFFE600, 0xFF000000]) {
      for (final bool dark in <bool>[false, true]) {
        final BrandTheme made = brandTheme(brand, dark: dark);
        final Tokens theme = Tokens.from(Color(brand), dark: dark);
        expect(theme.success, Color(made.success));
        expect(theme.warning, Color(made.warning));
      }
    }
  });

  test('they follow the page when only the page is changed', () {
    final Tokens night = Tokens.light.copyWith(background: Tokens.dark.background);
    expect(night.success, Tokens.dark.success);
    expect(night.warning, Tokens.dark.warning);
  });

  test('a theme can name its own, and they are kept through copyWith', () {
    const Color mint = Color(0xFF0B6B4F);
    const Color rust = Color(0xFF8C4A00);
    final Tokens brand = Tokens.light.copyWith(success: mint, warning: rust);
    expect(brand.success, mint);
    expect(brand.warning, rust);
    expect(brand.copyWith(radius: 4).success, mint);
    expect(
      const Tokens(
        background: Color(0xFFFFFFFF),
        surface: Color(0xFFF2F4F7),
        text: Color(0xFF14161A),
        muted: Color(0xFF555D6B),
        primary: Color(0xFF2456E6),
        onPrimary: Color(0xFFFFFFFF),
        danger: Color(0xFFB3261E),
        border: Color(0xFFD5D9E0),
        success: mint,
      ).success,
      mint,
    );
  });

  test('colours that cannot be read on the page are reported', () {
    final Tokens pale = Tokens.light.copyWith(success: const Color(0xFFB8F5CF), warning: const Color(0xFFFFE9A8));
    expect(pale.contrastProblems(), hasLength(2));
    expect(pale.contrastProblems().first, startsWith('success on background'));
    expect(pale.contrastProblems().last, startsWith('warning on background'));
  });

  test('a style reaches them as tints', () {
    expect(Tint.success.of(Tokens.light), Tokens.light.success);
    expect(Tint.warning.of(Tokens.dark), Tokens.dark.warning);
  });

  testWidgets('a callout that warns is announced, one that reports success is not', (WidgetTester tester) async {
    await tester.pumpWidget(
      const Preview(
        tokens: Tokens.light,
        child: Column([
          Callout('Two days of the trial are left.', tone: .warning),
          Callout('On this device and on the server.', tone: .success),
        ]),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    bool announced(String text) => tester
        .widgetList<fl.Semantics>(find.ancestor(of: find.text(text), matching: find.byType(fl.Semantics)))
        .any((fl.Semantics part) => part.properties.liveRegion ?? false);
    expect(announced('Two days of the trial are left.'), isTrue);
    expect(announced('On this device and on the server.'), isFalse);
  });

  testWidgets('a swipe action takes the new tones', (WidgetTester tester) async {
    await tester.pumpWidget(
      Preview(
        tokens: Tokens.light,
        child: Column([
          Swipe(
            end: [
              SwipeAction('Done', tone: .success, onTap: () {}),
              SwipeAction('Later', tone: .warning, onTap: () {}),
            ],
            child: const Tile('Order 1042'),
          ),
        ]),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.drag(find.text('Order 1042'), const Offset(-220, 0));
    await tester.pumpAndSettle();
    expect(find.text('Done'), findsOneWidget);
    await expectLater(tester, meetsGuideline(textContrastGuideline));
  });
}
