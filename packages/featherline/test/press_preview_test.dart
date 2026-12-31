import 'package:featherline/featherline.dart';
import 'package:flutter/widgets.dart' as fl;
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows what is built on Pressable in the states it is given', (WidgetTester tester) async {
    final seen = <String, Press>{};
    Widget chip(String label, {VoidCallback? onTap}) => Pressable(
      label: label,
      onTap: onTap,
      builder: (context, press) {
        seen[label] = press;
        return Box(press: press, center: true, [Text(label)]);
      },
    );

    await tester.pumpWidget(
      Preview(
        tokens: Tokens.light,
        child: Column([
          chip('Plain', onTap: () {}),
          PressPreview(hovered: true, child: chip('Hovered', onTap: () {})),
          PressPreview(pressed: true, child: chip('Pressed', onTap: () {})),
          PressPreview(focused: true, child: chip('Focused', onTap: () {})),
          PressPreview(hovered: true, pressed: true, focused: true, child: chip('Off')),
        ]),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));

    expect(seen['Plain']!.hovered || seen['Plain']!.pressed || seen['Plain']!.focused, false);
    expect(seen['Hovered']!.hovered, true);
    expect(seen['Pressed']!.pressed, true);
    expect(seen['Focused']!.focused, true);
    // A control that is switched off has none of these states.
    expect(seen['Off']!.enabled, false);
    expect(seen['Off']!.hovered || seen['Off']!.pressed || seen['Off']!.focused, false);

    // Held down, a control is dimmed, as it is under a real finger.
    final fl.FadeTransition dim = tester.widget(
      find.ancestor(of: find.text('Pressed'), matching: find.byType(fl.FadeTransition)).first,
    );
    expect(dim.opacity.value, 0.6);
  });

  testWidgets('a built-in button takes the look of the state shown', (WidgetTester tester) async {
    const Style look = Style(hovered: Style(fill: Tint.color(Color(0xFF123456))));
    await tester.pumpWidget(
      Preview(
        tokens: Tokens.light,
        child: Column([
          Button('Rest', style: look, onTap: () {}),
          PressPreview(
            hovered: true,
            child: Button('Hovered', style: look, onTap: () {}),
          ),
        ]),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    Color? fillOf(String label) =>
        (tester
                    .widget<fl.AnimatedContainer>(
                      find.ancestor(of: find.text(label), matching: find.byType(fl.AnimatedContainer)).first,
                    )
                    .decoration!
                as fl.BoxDecoration)
            .color;
    expect(fillOf('Hovered'), const Color(0xFF123456));
    expect(fillOf('Rest'), isNot(const Color(0xFF123456)));
  });
}
