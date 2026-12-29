import 'package:featherline/featherline.dart';
import 'package:featherline_check/featherline_check.dart';
import 'package:flutter/widgets.dart' as fl;
import 'package:flutter_test/flutter_test.dart';

/// A small label that can be pressed, built the way the manual says.
class Chip extends Component {
  const Chip(this.label, {super.key, required this.onTap, this.chosen = false, this.hover});

  final String label;
  final VoidCallback? onTap;
  final bool chosen;

  /// The look under the pointer, so a test can make it a bad one.
  final Style? hover;

  @override
  Widget build() => Pressable(
    label: label,
    selected: chosen,
    onTap: onTap,
    builder: (context, press) => Box(
      press: press,
      padding: .sm,
      style: Style(
        radius: 999,
        border: .border,
        hovered: hover,
        selected: const Style(fill: .primary, ink: .onPrimary, border: .primary),
      ),
      [Text(label, kind: .caption)],
    ),
  );
}

Set<String> kinds(List<Map<String, Object?>> problems) => {
  for (final Map<String, Object?> problem in problems) '${problem['kind']} while ${problem['state']}',
};

void main() {
  // The tool on itself: these also run as an ordinary component check.
  checkComponents({
    'Chip': () => Chip('Honey', onTap: () {}),
    'Chip, chosen': () => Chip('Honey', chosen: true, onTap: () {}),
    'Chip, switched off': () => const Chip('Honey', onTap: null),
    'Button': () => Button('Save the batch', onTap: () {}),
    'Row of chips': () => Row(wrap: true, [
      for (final String note in const ['Orange', 'Honey', 'Jasmine', 'Black tea', 'Cocoa', 'Red apple'])
        Chip(note, onTap: () {}),
    ]),
  }, reportPath: null);

  group('componentProblems', () {
    testWidgets('finds nothing wrong with a well made component', (WidgetTester tester) async {
      expect(await componentProblems(tester, () => Chip('Honey', onTap: () {})), isEmpty);
    });

    testWidgets('does not set off what the component does', (WidgetTester tester) async {
      var taps = 0;
      await componentProblems(tester, () => Chip('Honey', onTap: () => taps++));
      expect(taps, 0);
    });

    testWidgets('undoes what the component changed', (WidgetTester tester) async {
      final Cell<int> built = state(0);
      await componentProblems(tester, () {
        built.set(7);
        return const Text('Seven');
      });
      expect(built.peek(), 0);
    });

    testWidgets('reports a component that throws', (WidgetTester tester) async {
      final List<Map<String, Object?>> found = await componentProblems(tester, () => throw StateError('no beans'));
      expect(kinds(found), {'exception while rest'});
      expect(found.single['message'], contains('no beans'));
    });

    testWidgets('reports content that does not fit the width', (WidgetTester tester) async {
      final List<Map<String, Object?>> found = await componentProblems(
        tester,
        () => const fl.Row(children: [fl.SizedBox(width: 500, height: 20)]),
        width: 320,
      );
      expect(kinds(found), contains('overflow while rest'));
    });

    testWidgets('reports a tap target that is too small', (WidgetTester tester) async {
      final List<Map<String, Object?>> found = await componentProblems(
        tester,
        () => fl.Semantics(button: true, label: 'Tiny', onTap: () {}, child: const fl.SizedBox(width: 20, height: 20)),
      );
      expect(kinds(found), contains('tap-target while rest'));
    });

    testWidgets('reports text too close in colour to what is behind it', (WidgetTester tester) async {
      final List<Map<String, Object?>> found = await componentProblems(
        tester,
        () => const Box([
          Text('Hard to read'),
        ], style: Style(fill: Tint.color(Color(0xFFFFFFFF)), ink: Tint.color(Color(0xFFEEEEEE)))),
      );
      expect(kinds(found), contains('contrast while rest'));
    });

    testWidgets('reports a look that only goes wrong under the pointer', (WidgetTester tester) async {
      final List<Map<String, Object?>> found = await componentProblems(
        tester,
        () => Chip(
          'Honey',
          onTap: () {},
          hover: const Style(fill: Tint.color(Color(0xFFFFFFFF)), ink: Tint.color(Color(0xFFEEEEEE))),
        ),
      );
      expect(kinds(found), {'contrast while hovered'});
    });

    testWidgets('large text is checked too', (WidgetTester tester) async {
      expect(
        await componentProblems(tester, () => Button('Save the batch', onTap: () {}), width: 320, textScale: 2),
        isEmpty,
      );
    });
  });
}
