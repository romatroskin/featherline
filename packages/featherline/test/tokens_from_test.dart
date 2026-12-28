import 'dart:convert';

import 'package:featherline/featherline.dart';
import 'package:featherline/src/ui/screen.dart' show quillTheme;
import 'package:flutter_test/flutter_test.dart';

final Screen0 home = screen('/', homeView);

Widget homeView() => Page(title: 'Roastery', [Button('Save', onTap: () {})]);

void main() {
  test('a theme from a brand colour passes the check\'s contrast, light and dark', () {
    for (final int brand in [0xFF7A3EF0, 0xFFFFE600, 0xFF000000, 0xFFFFFFFF, 0xFF00A86B]) {
      expect(Tokens.from(Color(brand)).contrastProblems(), isEmpty);
      expect(Tokens.from(Color(brand), dark: true).contrastProblems(), isEmpty);
    }
  });

  test('the brand is the primary colour when it reads on white, and the rest keeps its defaults', () {
    final Tokens theme = Tokens.from(const Color(0xFF7A3EF0));
    expect(theme.primary, const Color(0xFF7A3EF0));
    expect(theme.background, const Color(0xFFFFFFFF));
    expect(theme.radius, Tokens.light.radius);
    expect(theme.unit, Tokens.light.unit);
    expect(Tokens.from(const Color(0xFF7A3EF0)).copyWith(radius: 8).radius, 8);
  });

  testWidgets('Preen shows a theme on the running app, and gives the app its own back', (WidgetTester tester) async {
    await tester.pumpWidget(App(home: home, screens: const [], store: MemoryStore(), secrets: MemoryStore()));
    await tester.pump(const Duration(milliseconds: 400));
    Tokens now() => TokenTheme.of(tester.element(find.text('Save')));
    expect(now().primary, Tokens.light.primary);

    final String asked = jsonEncode({
      'light': {'primary': 0xFF7A3EF0, 'radius': 4, 'unit': 5},
      'dark': {'primary': 0xFF9D71F4},
    });
    expect(jsonDecode(quillTheme(asked)), true);
    await tester.pump(const Duration(milliseconds: 400));
    expect(now().primary, const Color(0xFF7A3EF0));
    expect(now().radius, 4);
    expect(now().unit, 5);
    // What was not asked for stays as the app has it.
    expect(now().background, Tokens.light.background);

    expect(jsonDecode(quillTheme('null')), true);
    await tester.pump(const Duration(milliseconds: 400));
    expect(now().primary, Tokens.light.primary);
    expect(now().radius, Tokens.light.radius);
  });
}
