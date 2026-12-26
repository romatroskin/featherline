import 'package:featherline/featherline.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final item = screenOf<int>('/items/:id', (id) => Page(title: 'Item $id', [Text('Body $id')]));
  final home = screen('/', () => Page(title: 'Home', [Text('Welcome')]));
  late MemoryNotifier system;

  setUp(() async {
    system = MemoryNotifier();
    useNotifier(system);
    await usePermissions(MemoryPermissions());
  });

  testWidgets('tapping a notification opens its screen', (WidgetTester tester) async {
    await tester.pumpWidget(App(home: home, screens: [item]));
    await tester.pump(const Duration(milliseconds: 400));
    expect(await notify('Look at this', id: 'n', open: '/items/2'), true);

    system.tap('n');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Body 2'), findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a tap that starts the app opens the screen on top of home', (
    WidgetTester tester,
  ) async {
    // Tapped while the app was not running.
    noticeTapped('/items/5');
    await tester.pumpWidget(App(home: home, screens: [item]));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Body 5'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Welcome'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
