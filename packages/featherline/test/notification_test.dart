import 'package:featherline/core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late MemoryNotifier system;
  final soon = DateTime.now().add(const Duration(hours: 1));
  final later = DateTime.now().add(const Duration(hours: 2));

  setUp(() async {
    await openStore(MemoryStore());
    await usePermissions(MemoryPermissions());
    system = MemoryNotifier();
    useNotifier(system);
    onNoticeTapped(null);
  });

  group('notifications', () {
    test('the first one asks for permission, then shows', () async {
      final gate = MemoryPermissions();
      await usePermissions(gate);
      expect(await notify('Hello', body: 'World', id: 'a'), true);
      expect(gate.asked, [PermissionKind.notifications]);
      expect(system.posted['a']!.title, 'Hello');
      expect(system.posted['a']!.body, 'World');
      // Shown at once, so nothing is scheduled.
      expect(scheduledNotices(), isEmpty);
      await notify('Again', id: 'b');
      expect(gate.asked.length, 1);
    });

    test('nothing is shown when the user says no', () async {
      await usePermissions(MemoryPermissions(answers: {PermissionKind.notifications: Access.blocked}));
      expect(await notify('Hello', id: 'a'), false);
      expect(system.posted, isEmpty);
    });

    test('scheduled ones are listed soonest first and can be cancelled', () async {
      await notify('Second', at: later, id: 'b');
      await notify('First', at: soon, id: 'a', open: '/todos/1');
      expect(scheduledNotices().map((n) => n.title), ['First', 'Second']);
      expect(system.posted['a']!.at, soon);
      expect(scheduledNotices(now: soon.add(const Duration(minutes: 1))).map((n) => n.id), ['b']);

      await cancelNotice('a');
      expect(system.posted.keys, ['b']);
      expect(scheduledNotices().map((n) => n.id), ['b']);
      await cancelAllNotices();
      expect(system.posted, isEmpty);
      expect(scheduledNotices(), isEmpty);
    });

    test('the same id replaces the earlier one', () async {
      await notify('Old', at: soon, id: 'a');
      await notify('New', at: later, id: 'a');
      expect(scheduledNotices().single.title, 'New');
      expect(system.posted.length, 1);
    });

    test('a time that has passed is refused', () async {
      expect(await notify('Late', at: DateTime.now().subtract(const Duration(seconds: 1))), false);
      expect(system.posted, isEmpty);
    });

    test('the schedule survives a restart', () async {
      final store = MemoryStore();
      await openStore(store);
      await notify('Kept', at: soon, id: 'a', open: '/x');
      await openStore(MemoryStore());
      expect(scheduledNotices(), isEmpty);
      await openStore(MemoryStore(store.contents));
      final Notice kept = scheduledNotices().single;
      expect(kept.title, 'Kept');
      expect(kept.open, '/x');
      expect(kept.at!.difference(soon).inSeconds, 0);
    });

    test('a tap opens its path, at once or when the app is ready', () async {
      await notify('Open me', id: 'a', open: '/todos/1');
      await notify('No path', id: 'b');
      final opened = <String>[];
      // Tapped before the app is showing: kept until it is.
      system.tap('a');
      system.tap('b');
      expect(opened, isEmpty);
      onNoticeTapped(opened.add);
      expect(opened, ['/todos/1']);
      system.tap('a');
      expect(opened, ['/todos/1', '/todos/1']);
    });

    test('nothing reaches the system while an example or a check is running', () async {
      final journal = openJournal();
      expect(await notify('Preview', at: soon, id: 'a'), true);
      await cancelAllNotices();
      journal.rollback();
      expect(system.posted, isEmpty);
    });
  });
}
