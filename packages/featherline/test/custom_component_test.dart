import 'package:featherline/featherline.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/widgets.dart'
    show Border, BorderRadius, BoxDecoration, DecoratedBox, Size, StatelessWidget;
import 'package:flutter_test/flutter_test.dart';

/// A component written the way an app would write one.
class Chip extends StatelessWidget {
  const Chip(this.label, {super.key, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    label: label,
    onTap: onTap,
    builder: (context, focused) => Box(focused: focused, radius: 999, [Text(label, kind: .caption)]),
  );
}

BoxDecoration decorationIn(WidgetTester tester, Finder within) => tester
    .widget<DecoratedBox>(find.descendant(of: within, matching: find.byType(DecoratedBox)).first)
    .decoration as BoxDecoration;

void main() {
  testWidgets('a component built on Pressable is tappable, large enough and announced', (
    WidgetTester tester,
  ) async {
    final handle = tester.ensureSemantics();
    var taps = 0;
    final home = screen(
      '/',
      () => Page(title: 'Filters', [
        Row([Chip('Open', onTap: () => taps++), Chip('Archived', onTap: null)]),
      ]),
    );
    await tester.pumpWidget(App(home: home));
    await tester.pump(const Duration(milliseconds: 400));

    final Size size = tester.getSize(find.byType(Chip).first);
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));

    await tester.tap(find.byType(Chip).first);
    expect(taps, 1);
    // A disabled one does nothing.
    await tester.tap(find.byType(Chip).last);
    expect(taps, 1);

    expect(
      tester.getSemantics(find.bySemanticsLabel('Open')),
      containsSemantics(label: 'Open', isButton: true, hasTapAction: true, isEnabled: true),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Archived')),
      containsSemantics(label: 'Archived', isButton: true, isEnabled: false),
    );
    // The label is announced once, not once more for the text inside.
    expect(find.bySemanticsLabel('Open'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    handle.dispose();
  });

  testWidgets('a box on the brand colour draws its text in the colour made for it', (
    WidgetTester tester,
  ) async {
    final home = screen('/', () => Page(title: 'Card', [Box(fill: .primary, [Text('On brand')])]));
    await tester.pumpWidget(App(home: home));
    await tester.pump(const Duration(milliseconds: 400));
    final paragraph = tester.renderObject<RenderParagraph>(find.text('On brand'));
    expect(paragraph.text.style!.color, Tokens.light.onPrimary);
    expect(decorationIn(tester, find.byType(Box)).color, Tokens.light.primary);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('the look of every button and field is set once in the tokens', (
    WidgetTester tester,
  ) async {
    final name = state('');
    final Tokens brand = Tokens.light.copyWith(
      button: const ButtonLook(radius: 999, uppercase: true, outlineSecondary: true),
      input: const InputLook(filled: false, underline: true),
    );
    final home = screen(
      '/',
      () => Page(title: 'Brand', [
        Input(name, label: 'Name'),
        Button('Save', onTap: () {}),
        Button('Cancel', kind: .secondary, onTap: () {}),
      ]),
    );
    await tester.pumpWidget(App(home: home, light: brand, dark: brand));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('SAVE'), findsOneWidget);
    expect(find.text('Save'), findsNothing);
    final BoxDecoration primary = decorationIn(tester, find.widgetWithText(Button, 'SAVE'));
    expect(primary.borderRadius, BorderRadius.circular(999));
    expect(primary.color, brand.primary);

    final BoxDecoration secondary = decorationIn(tester, find.widgetWithText(Button, 'CANCEL'));
    expect(secondary.color, isNull);
    expect(secondary.border, isNotNull);

    final BoxDecoration field = decorationIn(tester, find.byType(Input));
    expect(field.color, isNull);
    expect(field.borderRadius, isNull);
    final border = field.border! as Border;
    expect(border.top.width, 0);
    expect(border.bottom.width, greaterThan(0));

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('without a look, components are as before', (WidgetTester tester) async {
    final home = screen('/', () => Page(title: 'Plain', [Button('Save', onTap: () {})]));
    await tester.pumpWidget(App(home: home));
    await tester.pump(const Duration(milliseconds: 400));
    final BoxDecoration plain = decorationIn(tester, find.byType(Button));
    expect(plain.borderRadius, BorderRadius.circular(Tokens.light.radius));
    expect(plain.color, Tokens.light.primary);
    expect(find.text('Save'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
