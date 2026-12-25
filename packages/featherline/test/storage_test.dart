import 'package:featherline/featherline.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:shared_preferences_platform_interface/types.dart';

void main() {
  final visits = stored('w.visits', 0);
  final home = screen(
    '/',
    () => Page(title: 'Home', [
      Text('Visits: ${visits()}'),
      Button('Count', onTap: () => visits.update((n) => n + 1)),
    ]),
  );

  tearDown(() => useStore(MemoryStore()));

  testWidgets('the app restores saved state from the device and saves changes', (
    WidgetTester tester,
  ) async {
    final device = InMemorySharedPreferencesAsync.withData(<String, Object>{
      'featherline.w.visits': '41',
    });
    SharedPreferencesAsyncPlatform.instance = device;

    await tester.pumpWidget(App(home: home, store: DeviceStore()));
    // Nothing is shown until saved state has been read.
    expect(find.text('Home'), findsNothing);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Visits: 41'), findsOneWidget);

    await tester.tap(find.text('Count'));
    await tester.pump();
    expect(find.text('Visits: 42'), findsOneWidget);
    expect(
      await device.getString('featherline.w.visits', const SharedPreferencesOptions()),
      '42',
    );

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('the next start sees what the last one saved', (WidgetTester tester) async {
    final device = InMemorySharedPreferencesAsync.empty();
    SharedPreferencesAsyncPlatform.instance = device;

    await tester.pumpWidget(App(home: home, store: DeviceStore()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Visits: 0'), findsOneWidget);
    await tester.tap(find.text('Count'));
    await tester.pump();
    await tester.pumpWidget(const SizedBox.shrink());

    // A fresh store over the same device storage stands in for a restart.
    useStore(MemoryStore());
    expect(visits(), 0);
    await tester.pumpWidget(App(home: home, store: DeviceStore()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Visits: 1'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('under test the app keeps saved state in memory and shows at once', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(App(home: home));
    expect(find.text('Visits: 0'), findsOneWidget);
    await tester.tap(find.text('Count'));
    await tester.pump();
    expect(find.text('Visits: 1'), findsOneWidget);
    expect(activeStore, isA<MemoryStore>());
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a store given to the app supplies the starting values', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(App(home: home, store: MemoryStore({'w.visits': '7'})));
    expect(find.text('Visits: 7'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
