import 'package:featherline/featherline.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_test/flutter_test.dart';

void main() {
  var online = false;
  final saved = <String>[];
  final save = queued('w.save', (String note) async {
    if (!online) {
      throw StateError('no connection');
    }
    saved.add(note);
  });
  final notes = screen(
    '/',
    () => Page(title: 'Notes', [
      Text(outbox.waiting == 0 ? 'All saved' : '${outbox.waiting} waiting'),
      Button('Save', onTap: () => save('note')),
    ]),
  );

  setUp(() {
    outbox.retryDelay = null;
    online = false;
    saved.clear();
  });

  tearDown(() {
    outbox.reset();
    useStore(MemoryStore());
  });

  testWidgets('a write made without a connection goes out when the app returns', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(App(home: notes, store: MemoryStore()));
    await tester.pump();
    expect(find.text('All saved'), findsOneWidget);

    await tester.tap(find.text('Save'));
    await tester.pump();
    await tester.pump();
    expect(find.text('1 waiting'), findsOneWidget);
    expect(saved, isEmpty);

    online = true;
    for (final AppLifecycleState state in <AppLifecycleState>[
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump();
    await tester.pump();
    expect(saved, ['note']);
    expect(find.text('All saved'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a write left waiting by the last run goes out at the next start', (
    WidgetTester tester,
  ) async {
    online = true;
    final store = MemoryStore({'_outbox': '[{"id":1,"name":"w.save","value":"from last time"}]'});
    await tester.pumpWidget(App(home: notes, store: store));
    await tester.pump();
    await tester.pump();
    expect(saved, ['from last time']);
    expect(store.read('_outbox'), '[]');
    expect(find.text('All saved'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a failed write is retried after a wait', (WidgetTester tester) async {
    outbox.retryDelay = const Duration(seconds: 2);
    await tester.pumpWidget(App(home: notes, store: MemoryStore()));
    await tester.tap(find.text('Save'));
    await tester.pump();
    await tester.pump();
    expect(find.text('1 waiting'), findsOneWidget);

    online = true;
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    expect(saved, ['note']);
    expect(find.text('All saved'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
