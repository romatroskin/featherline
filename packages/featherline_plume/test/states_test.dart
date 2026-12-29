import 'package:featherline/featherline.dart';
import 'package:featherline_plume/featherline_plume.dart';
import 'package:flutter/widgets.dart' as fl;
import 'package:flutter_test/flutter_test.dart';

/// A component of an app's own, with a look for each state.
class Chip extends Component {
  const Chip(this.label, {super.key, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  static final List<String> seen = <String>[];

  @override
  Widget build() => Pressable(
    label: label,
    onTap: onTap,
    builder: (context, press) {
      seen.add(
        '${press.hovered ? 'hovered' : ''}${press.pressed ? 'pressed' : ''}${press.focused ? 'focused' : ''}'
        '${press.enabled ? '' : 'off'}',
      );
      return Box(press: press, center: true, [Text(label)]);
    },
  );
}

Future<void> open(WidgetTester tester, fl.Size size, Widget sheet) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(sheet);
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  setUp(Chip.seen.clear);

  testWidgets('shows each component in four states, in light and in dark', (WidgetTester tester) async {
    await open(tester, const fl.Size(1100, 900), PlumeStates({'Chip': () => Chip('Honey', onTap: () {})}));

    expect(find.text('Chip'), findsOneWidget);
    for (final String heading in <String>['Light', 'Dark', 'Rest', 'Hovered', 'Pressed', 'Focused']) {
      expect(find.text(heading), findsOneWidget, reason: heading);
    }
    expect(find.text('Honey'), findsNWidgets(8));
    // Two copies of each state, one per theme.
    expect(Chip.seen.toSet(), <String>{'', 'hovered', 'pressed', 'focused'});
    for (final String state in <String>['', 'hovered', 'pressed', 'focused']) {
      expect(Chip.seen.where((String seen) => seen == state).length, 2, reason: state);
    }

    // The copies are in their own themes: half on the light background,
    // half on the dark one.
    final Iterable<Tokens> themes = tester
        .widgetList<TokenSurface>(find.ancestor(of: find.text('Honey'), matching: find.byType(TokenSurface)))
        .map((TokenSurface surface) => surface.tokens);
    expect(themes.where((Tokens tokens) => identical(tokens, Tokens.dark)).length, greaterThanOrEqualTo(4));
    expect(themes.where((Tokens tokens) => identical(tokens, Tokens.light)).length, greaterThanOrEqualTo(4));
  });

  testWidgets('a component that is switched off is shown in no state', (WidgetTester tester) async {
    await open(tester, const fl.Size(1100, 900), PlumeStates({'Chip, off': () => const Chip('Honey', onTap: null)}));
    expect(Chip.seen.toSet(), <String>{'off'});
  });

  testWidgets('on a narrow window the states follow one another, and nothing overflows', (WidgetTester tester) async {
    await open(
      tester,
      const fl.Size(390, 844),
      PlumeStates({'Chip': () => Chip('Honey', onTap: () {}), 'Button': () => Button('Save the batch', onTap: () {})}),
    );
    expect(find.text('Light'), findsNothing);
    expect(find.text('Rest'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the text size at the top applies to every copy', (WidgetTester tester) async {
    await open(tester, const fl.Size(1100, 900), PlumeStates({'Chip': () => Chip('Honey', onTap: () {})}));
    final double normal = tester.getSize(find.text('Honey').first).height;
    await tester.tap(find.text('2.0x'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.getSize(find.text('Honey').first).height, greaterThan(normal * 1.6));
  });

  testWidgets('a copy still works: it can be tapped', (WidgetTester tester) async {
    var taps = 0;
    await open(tester, const fl.Size(1100, 900), PlumeStates({'Chip': () => Chip('Honey', onTap: () => taps++)}));
    await tester.tap(find.text('Honey').first);
    expect(taps, 1);
  });

  testWidgets('a component that throws shows its error and the rest still show', (WidgetTester tester) async {
    await open(
      tester,
      const fl.Size(1100, 900),
      PlumeStates({'Broken': () => throw StateError('no beans'), 'Chip': () => Chip('Honey', onTap: () {})}),
    );
    expect(find.textContaining('no beans'), findsNWidgets(8));
    expect(find.text('Honey'), findsNWidgets(8));
  });
}
