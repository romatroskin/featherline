import 'package:featherline/featherline.dart';
import 'package:flutter_test/flutter_test.dart';

Widget homeView() => Page(title: 'Home', [Text('Welcome')]);
Widget itemView(int id) => Page(title: 'Item $id', [Text('Body $id')]);

class Views {
  static Widget settingsView() => Page(title: 'Settings', [Text('Options')]);
}

void main() {
  test('a screen knows whether its body is a named function', () {
    expect(screen('/', homeView).bodyIsNamed, isTrue);
    expect(screen('/settings', Views.settingsView).bodyIsNamed, isTrue);
    expect(screenOf<int>('/items/:id', itemView).bodyIsNamed, isTrue);

    expect(screen('/inline', () => Page(title: 'Inline', [Text('x')])).bodyIsNamed, isFalse);
    expect(
      screenOf<int>('/inline/:id', (id) => Page(title: 'Inline $id', [Text('x')])).bodyIsNamed,
      isFalse,
    );
  });

  testWidgets('a screen with a named body works like any other', (WidgetTester tester) async {
    final item = screenOf<int>('/items/:id', itemView);
    final home = screen('/', homeView);
    await tester.pumpWidget(App(home: home, screens: [item]));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Welcome'), findsOneWidget);
    item.go(4)();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Body 4'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('texts written as a function follow the language', () {
    String title() => byLanguage({'en': 'Todos', 'es': 'Tareas'});
    setLocale('es');
    expect(title(), 'Tareas');
    setLocale('es-MX');
    expect(title(), 'Tareas');
    setLocale('fr');
    expect(title(), 'Todos');
    final seen = <String>[];
    final e = effect(() => seen.add(title()));
    setLocale('es');
    expect(seen, ['Todos', 'Tareas']);
    e.dispose();
    setLocale(null);
  });
}
