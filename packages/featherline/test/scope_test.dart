import 'package:featherline/core.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> settle() async {
  for (var i = 0; i < 6; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  setUp(() async {
    await openStore(MemoryStore());
    await openSecretStore(MemoryStore());
    outbox.retryDelay = null;
    outbox.reset();
  });

  group('a scope for the signed-in user', () {
    test('nothing is fetched while nobody is signed in, and it starts on sign-in', () async {
      final who = state<String?>(null);
      final session = scope('s1', who.call);
      var fetches = 0;
      final profile = session.resource(() async {
        fetches++;
        return 'profile of ${session.key}';
      });
      final items = session.paged<String, int>((cursor) async => Chunk(['${session.key} item']));
      final watching = effect(() {
        profile();
        items();
      });
      await settle();
      expect(session.isOpen, false);
      expect(fetches, 0);
      expect(profile.peek().hasData, false);
      expect(() => session.key, throwsStateError);

      who.set('ana');
      await settle();
      expect(session.isOpen, true);
      expect(session.key, 'ana');
      expect(profile.data, 'profile of ana');
      expect(items.data, ['ana item']);
      expect(fetches, 1);
      watching.dispose();
    });

    test('signing out resets everything made through it, on screen and on the device', () async {
      final store = MemoryStore();
      await openStore(store);
      final who = state<String?>('ana');
      final session = scope('s2', who.call);
      final filter = session.state('all');
      final draft = session.stored('s2.draft', '');
      final repos = session.resource(() async => ['a', 'b'], cache: 's2.repos', shape: listOf<String>());
      final sent = <String>[];
      var reachable = false;
      final post = session.queued('s2.post', (String text) async {
        if (!reachable) {
          throw StateError('offline');
        }
        sent.add(text);
      });
      final watching = effect(() => repos());
      await settle();
      filter.set('open');
      draft.set('half a thought');
      post('hello');
      await settle();
      expect(store.read('s2.draft'), isNotNull);
      expect(store.read('cache.s2.repos'), isNotNull);
      expect(post.pending, ['hello']);

      who.set(null);
      await settle();
      expect(filter(), 'all');
      expect(draft(), '');
      expect(repos.peek().hasData, false);
      expect(post.pending, isEmpty);
      expect(store.read('s2.draft'), null);
      expect(store.read('cache.s2.repos'), null);

      // The write that was waiting is never sent, not even later.
      reachable = true;
      await outbox.flush();
      expect(sent, isEmpty);
      watching.dispose();
    });

    test('a different user signing in sees none of the first one\'s data', () async {
      final who = state<String?>('ana');
      final session = scope('s3', who.call);
      final note = session.state('');
      final inbox = session.resource(() async => 'inbox of ${session.key}');
      final seen = <String?>[];
      final watching = effect(() => seen.add(inbox().data));
      await settle();
      note.set('ana wrote this');
      who.set('leo');
      await settle();
      expect(note(), '');
      expect(inbox.data, 'inbox of leo');
      // Leo's screen never showed Ana's inbox.
      expect(seen, [null, 'inbox of ana', null, 'inbox of leo']);
      watching.dispose();
    });

    test('a user found signed in at start keeps what was kept for them', () async {
      final token = secret('s4.token');
      final session = scope('s4', token.call);
      final repos = session.resource<List<String>>(
        () async => throw StateError('no connection'),
        cache: 's4.repos',
        shape: listOf<String>(),
      );
      // The app starts: both stores are read back from the device.
      await openStore(MemoryStore({'cache.s4.repos': '{"v":["kept"]}', '_scope.s4': '["cache.s4.repos"]'}));
      await openSecretStore(MemoryStore({'s4.token': '"abc"'}));
      expect(session.isOpen, true);
      final watching = effect(() => repos());
      await settle();
      expect(repos.data, ['kept']);
      expect(activeStore.read('cache.s4.repos'), '{"v":["kept"]}');
      watching.dispose();
    });

    test('what an untouched member saved earlier is also forgotten at sign-out', () async {
      // An earlier run saved a draft through a member that this run never
      // creates, because the screen using it is never opened.
      final store = MemoryStore({'s5.draft': '"left behind"', '_scope.s5': '["s5.draft"]'});
      await openStore(store);
      final who = state<String?>('ana');
      final session = scope('s5', who.call);
      expect(session.isOpen, true);
      who.set(null);
      await settle();
      expect(store.read('s5.draft'), null);
    });

    test('anything resettable can be made to belong to it', () async {
      final who = state<String?>('ana');
      final session = scope('s6', who.call);
      final title = field('', [required()]);
      final entry = session.own(form([title], submit: () async {}));
      title.set('typed');
      who.set(null);
      await settle();
      expect(title(), '');
      expect(entry.submitError, null);
    });
  });

  group('a paged list kept on the device', () {
    test('shows what it had at the next start, also when loading fails', () async {
      final store = MemoryStore();
      await openStore(store);
      final first = paged<String, int>(
        (cursor) async => Chunk(['p${cursor ?? 0}'], next: (cursor ?? 0) < 2 ? (cursor ?? 0) + 1 : null),
        cache: 'p.list',
      );
      final w1 = effect(() => first());
      await settle();
      await first.loadMore();
      expect(first.data, ['p0', 'p1']);
      expect(store.read('cache.p.list'), '{"v":["p0","p1"]}');
      w1.dispose();

      await openStore(MemoryStore(store.contents));
      final next = paged<String, int>((cursor) async => throw StateError('no connection'), cache: 'p.list');
      expect(next().data, ['p0', 'p1']);
      await settle();
      expect(next(), isA<Failed<List<String>>>());
      expect(next.data, ['p0', 'p1']);
    });

    test('uses the item shape, keeps local changes, and keeps no more than its limit', () async {
      final store = MemoryStore();
      await openStore(store);
      final dates = paged<DateTime, int>(
        (cursor) async => Chunk([for (var day = 1; day <= 5; day++) DateTime.utc(2027, 1, day)]),
        cache: 'p.dates',
        shape: date,
        cacheLimit: 3,
      );
      final watching = effect(() => dates());
      await settle();
      expect(store.read('cache.p.dates'), contains('2027-01-03'));
      expect(store.read('cache.p.dates'), isNot(contains('2027-01-04')));
      dates.mutate((all) => [DateTime.utc(2026, 12, 31), ...all]);
      expect(store.read('cache.p.dates'), contains('2026-12-31'));
      watching.dispose();
    });

    test('does not fetch until its condition holds', () async {
      final ready = state(false);
      var fetches = 0;
      final list = paged<int, int>((cursor) async {
        fetches++;
        return const Chunk([1]);
      }, when: ready.call);
      final watching = effect(() => list());
      await settle();
      expect(fetches, 0);
      ready.set(true);
      await settle();
      expect(list.data, [1]);
      watching.dispose();
    });
  });
}
