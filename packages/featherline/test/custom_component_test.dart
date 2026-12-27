import 'package:featherline/featherline.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/widgets.dart' show AnimatedContainer, Border, BorderRadius, BoxDecoration, LinearGradient, Size;
import 'package:flutter_test/flutter_test.dart';

/// A component written the way an app would write one.
class Chip extends Component {
  const Chip(this.label, {super.key, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build() => Pressable(
    label: label,
    onTap: onTap,
    builder: (context, press) => Box(
      press: press,
      style: const Style(
        radius: 999,
        hovered: Style(fill: .primary, ink: .onPrimary),
      ),
      [Text(label, kind: .caption)],
    ),
  );
}

/// A component with state of its own.
class Counter extends Component {
  const Counter(this.label, {super.key});

  final String label;

  static int builds = 0;

  @override
  Widget build() {
    builds++;
    final count = keep('count', () => state(0));
    return Button('$label: ${count()}', onTap: () => count.update((n) => n + 1));
  }
}

BoxDecoration decorationIn(WidgetTester tester, Finder within) =>
    tester
            .widget<AnimatedContainer>(find.descendant(of: within, matching: find.byType(AnimatedContainer)).first)
            .decoration!
        as BoxDecoration;

void main() {
  testWidgets('a component built on Pressable is tappable, large enough and announced', (WidgetTester tester) async {
    final handle = tester.ensureSemantics();
    var taps = 0;
    final home = screen(
      '/',
      () => Page(title: 'Filters', [
        Row([Chip('Open', onTap: () => taps++), const Chip('Archived', onTap: null)]),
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
      isSemantics(label: 'Open', isButton: true, hasTapAction: true, isEnabled: true),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Archived')),
      isSemantics(label: 'Archived', isButton: true, isEnabled: false),
    );
    expect(find.bySemanticsLabel('Open'), findsOneWidget);
    expect(decorationIn(tester, find.byType(Chip).first).borderRadius, BorderRadius.circular(999));

    await tester.pumpWidget(const SizedBox.shrink());
    handle.dispose();
  });

  testWidgets('a component keeps its own state and rebuilds alone', (WidgetTester tester) async {
    final shown = state(true);
    final other = state(0);
    var screenBuilds = 0;
    final home = screen('/', () {
      screenBuilds++;
      return Page(title: 'Counters ${other()}', [const Counter('A'), if (shown()) const Counter('B')]);
    });
    await tester.pumpWidget(App(home: home));
    await tester.pump(const Duration(milliseconds: 400));
    final int screenBuildsAtStart = screenBuilds;

    await tester.tap(find.text('A: 0'));
    await tester.pump();
    await tester.tap(find.text('A: 1'));
    await tester.pump();
    // Each instance has its own count, and the screen did not rebuild.
    expect(find.text('A: 2'), findsOneWidget);
    expect(find.text('B: 0'), findsOneWidget);
    expect(screenBuilds, screenBuildsAtStart);

    // The screen rebuilding for its own reasons does not reset a component.
    other.set(1);
    await tester.pump();
    expect(screenBuilds, screenBuildsAtStart + 1);
    expect(find.text('A: 2'), findsOneWidget);

    // Leaving the tree lets the state go; coming back starts fresh.
    await tester.tap(find.text('B: 0'));
    await tester.pump();
    expect(find.text('B: 1'), findsOneWidget);
    shown.set(false);
    await tester.pump();
    shown.set(true);
    await tester.pump();
    expect(find.text('B: 0'), findsOneWidget);
    expect(find.text('A: 2'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('state kept by a screen starts fresh each time the screen opens', (WidgetTester tester) async {
    var effectsRunning = 0;
    final search = screen('/search', () {
      final query = keep('query', () => state(''));
      keep('log', () {
        effectsRunning++;
        return effect(() => query());
      });
      return Page(title: 'Search', [Text('Query: ${query()}'), Button('Type', onTap: () => query.set('milk'))]);
    });
    final home = screen('/', () => Page(title: 'Home', [Button('Search', onTap: search.go())]));
    await tester.pumpWidget(App(home: home, screens: [search]));
    await tester.pump(const Duration(milliseconds: 400));

    Future<void> open() async {
      await tester.tap(find.text('Search').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
    }

    await open();
    await tester.tap(find.text('Type'));
    await tester.pump();
    expect(find.text('Query: milk'), findsOneWidget);
    expect(effectsRunning, 1);

    await tester.tap(find.byType(BackButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await open();
    expect(find.text('Query: '), findsOneWidget);
    expect(effectsRunning, 2);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('tokens are available while building, and only then', (WidgetTester tester) async {
    late Tokens seen;
    final Tokens brand = Tokens.light.copyWith(radius: 3);
    final home = screen('/', () {
      seen = tokens;
      return Page(title: 'Tokens', [Text('x')]);
    });
    await tester.pumpWidget(App(home: home, light: brand, dark: brand));
    await tester.pump(const Duration(milliseconds: 400));
    expect(seen.radius, 3);
    expect(() => tokens, throwsStateError);
    expect(() => keep('late', () => 1), throwsStateError);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('styles layer, and a state changes only what it names', () {
    const base = Style(fill: .surface, radius: 8, padX: .md, pressed: Style(opacity: 0.8));
    const brand = Style(
      radius: 999,
      pressed: Style(shadow: 0),
      hovered: Style(fill: .primary),
    );
    final Style look = base.merge(brand);
    expect(look.fill, Tint.surface);
    expect(look.radius, 999);
    expect(look.padX, Gap.md);

    final Style pressed = look.at(const Press(pressed: true));
    expect(pressed.opacity, 0.8);
    expect(pressed.shadow, 0);
    expect(pressed.fill, Tint.surface);

    final Style hovered = look.at(const Press(hovered: true));
    expect(hovered.fill, Tint.primary);
    expect(hovered.opacity, isNull);

    expect(Tint.primary.of(Tokens.dark), Tokens.dark.primary);
    expect(Tint.none.of(Tokens.light), isNull);
    expect(const Tint.color(Color(0xFF112233)).of(Tokens.dark), const Color(0xFF112233));
  });

  testWidgets('a box on the brand colour draws its text in the colour made for it', (WidgetTester tester) async {
    final home = screen(
      '/',
      () => Page(title: 'Card', [
        Box(fill: .primary, [Text('On brand')]),
        Box(style: const Style(gradient: [Tint.primary, Tint.danger], shadow: 6, ink: .onPrimary), [Text('Gradient')]),
      ]),
    );
    await tester.pumpWidget(App(home: home));
    await tester.pump(const Duration(milliseconds: 400));
    final paragraph = tester.renderObject<RenderParagraph>(find.text('On brand'));
    expect(paragraph.text.style!.color, Tokens.light.onPrimary);
    expect(decorationIn(tester, find.byType(Box).first).color, Tokens.light.primary);

    final BoxDecoration fancy = decorationIn(tester, find.byType(Box).last);
    expect((fancy.gradient! as LinearGradient).colors, [Tokens.light.primary, Tokens.light.danger]);
    expect(fancy.boxShadow, isNotEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('the app restyles every button and field, and one button can differ', (WidgetTester tester) async {
    final name = state('');
    final Tokens brand = Tokens.light.copyWith(
      styles: const Styles(
        button: Style(radius: 999, uppercase: true),
        secondaryButton: Style(fill: .none, border: .border),
        input: Style(fill: .none, underline: true),
      ),
    );
    final home = screen(
      '/',
      () => Page(title: 'Brand', [
        Input(name, label: 'Name'),
        Button('Save', onTap: () {}),
        Button('Cancel', kind: .secondary, onTap: () {}),
        Button(
          'Delete',
          onTap: () {},
          style: const Style(fill: .danger, radius: 0, uppercase: false),
        ),
      ]),
    );
    await tester.pumpWidget(App(home: home, light: brand, dark: brand));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('SAVE'), findsOneWidget);
    final BoxDecoration primary = decorationIn(tester, find.widgetWithText(Button, 'SAVE'));
    expect(primary.borderRadius, BorderRadius.circular(999));
    expect(primary.color, brand.primary);

    final BoxDecoration secondary = decorationIn(tester, find.widgetWithText(Button, 'CANCEL'));
    expect(secondary.color, isNull);
    expect(secondary.border, isNotNull);

    // One button with its own look, on top of the app's.
    final BoxDecoration single = decorationIn(tester, find.widgetWithText(Button, 'Delete'));
    expect(single.color, brand.danger);
    expect(single.borderRadius, BorderRadius.circular(0));

    final BoxDecoration field = decorationIn(tester, find.byType(Input));
    expect(field.color, isNull);
    expect(field.borderRadius, isNull);
    final border = field.border! as Border;
    expect(border.top.width, 0);
    expect(border.bottom.width, greaterThan(0));

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a style changes while the button is pressed', (WidgetTester tester) async {
    final home = screen(
      '/',
      () => Page(title: 'Press', [
        Button(
          'Hold',
          onTap: () {},
          style: const Style(pressed: Style(fill: .danger)),
        ),
      ]),
    );
    await tester.pumpWidget(App(home: home));
    await tester.pump(const Duration(milliseconds: 400));
    expect(decorationIn(tester, find.byType(Button)).color, Tokens.light.primary);

    final gesture = await tester.startGesture(tester.getCenter(find.byType(Button)));
    await tester.pump();
    expect(decorationIn(tester, find.byType(Button)).color, Tokens.light.danger);
    await gesture.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(decorationIn(tester, find.byType(Button)).color, Tokens.light.primary);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('without any style, components look as before', (WidgetTester tester) async {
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
