import 'package:featherline/core.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> settle() async {
  for (var i = 0; i < 5; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  var online = true;
  final sent = <String>[];
  final rename = queued('t.rename', (String name) async {
    if (!online) {
      throw StateError('no connection');
    }
    if (name == 'forbidden') {
      throw const Rejected('name not allowed');
    }
    sent.add(name);
  });
  final count = queued('t.count', (int n) async {
    if (n < 0) {
      throw ArgumentError('negative');
    }
    sent.add('count $n');
  }, rejectIf: (error) => error is ArgumentError);
  final volume = queued(
    't.volume',
    (String change) async {
      if (!online) {
        throw StateError('no connection');
      }
      sent.add('volume $change');
    },
    // "radio=7" is about the radio.
    about: (String change) => change.split('=').first,
  );
  final refused = <String>[];
  final label = queued(
    't.label',
    (String text) async {
      if (!online) {
        throw StateError('no connection');
      }
      if (text.startsWith('bad')) {
        throw const Rejected('not allowed');
      }
      sent.add('label $text');
    },
    onRejected: (String text, Object error) {
      refused.add('$text: $error');
      if (text == 'bad and faulty') {
        throw StateError('a fault while putting things back');
      }
    },
  );

  setUp(() async {
    await openStore(MemoryStore());
    outbox.retryDelay = null;
    outbox.reset();
    online = true;
    sent.clear();
    refused.clear();
    await settle();
  });

  group('queued writes', () {
    test('are sent at once when sending works', () async {
      rename('a');
      expect(outbox.waiting, 1);
      await settle();
      expect(sent, ['a']);
      expect(outbox.waiting, 0);
      expect(outbox.stalled, false);
    });

    test('wait when sending fails, and go out later in the order made', () async {
      online = false;
      rename('a');
      count(1);
      rename('b');
      await settle();
      expect(sent, isEmpty);
      expect(outbox.waiting, 3);
      expect(outbox.stalled, true);
      expect(outbox.lastError, isA<StateError>());
      expect(rename.pending, ['a', 'b']);
      expect(count.pending, [1]);

      var drained = 0;
      outbox.onDrained(() => drained++);
      online = true;
      await outbox.flush();
      expect(sent, ['a', 'count 1', 'b']);
      expect(outbox.waiting, 0);
      expect(outbox.stalled, false);
      expect(outbox.lastError, null);
      expect(drained, 1);
    });

    test('survive a restart', () async {
      final store = MemoryStore();
      await openStore(store);
      online = false;
      rename('kept');
      await settle();
      expect(store.read('_outbox'), contains('"kept"'));

      // A new store with the same contents stands in for the next start.
      await openStore(MemoryStore());
      expect(outbox.waiting, 0);
      await openStore(MemoryStore(store.contents));
      expect(outbox.waiting, 1);
      online = true;
      await outbox.flush();
      expect(sent, ['kept']);
    });

    test('a refused write is set aside and does not block the rest', () async {
      rename('forbidden');
      rename('fine');
      count(-1);
      await settle();
      expect(sent, ['fine']);
      expect(outbox.waiting, 0);
      expect(outbox.failed.map((f) => '${f.name}: ${f.value}: ${f.error}'), [
        't.rename: forbidden: name not allowed',
        't.count: -1: Invalid argument(s): negative',
      ]);

      outbox.discard(outbox.failed.last);
      expect(outbox.failed.length, 1);
      outbox.retry(outbox.failed.single);
      await settle();
      // Still refused, so it is set aside again.
      expect(outbox.failed.single.value, 'forbidden');
      expect(outbox.waiting, 0);
    });

    test('of several waiting writes about the same thing, only the last is sent', () async {
      online = false;
      volume('radio=3');
      volume('tv=1');
      volume('radio=5');
      volume('radio=7');
      await settle();
      expect(outbox.waiting, 2);
      expect(volume.pending, ['tv=1', 'radio=7']);
      online = true;
      await outbox.flush();
      expect(sent, ['volume tv=1', 'volume radio=7']);
    });

    test('writes that reach the server at once are all sent', () async {
      volume('radio=3');
      await settle();
      volume('radio=5');
      await settle();
      expect(sent, ['volume radio=3', 'volume radio=5']);
    });

    test('a write of another kind about the same thing is left alone', () async {
      online = false;
      volume('radio=3');
      rename('radio');
      volume('radio=4');
      await settle();
      expect(outbox.waiting, 2);
      online = true;
      await outbox.flush();
      expect(sent, ['radio', 'volume radio=4']);
    });

    test('a refused write tells the app, so it can put back what it showed', () async {
      label('bad');
      label('good');
      await settle();
      expect(refused, ['bad: Rejected: not allowed']);
      expect(sent, ['label good']);
      expect(outbox.failed.single.value, 'bad');
    });

    test('the app is told when the refusal comes later, not while the write waits', () async {
      online = false;
      label('bad');
      await settle();
      expect(refused, isEmpty);
      online = true;
      await outbox.flush();
      expect(refused, ['bad: Rejected: not allowed']);
    });

    test('a fault while putting things back does not stop the other writes', () async {
      label('bad and faulty');
      label('good');
      await settle();
      expect(refused.length, 1);
      expect(sent, ['label good']);
    });

    test('are tried again by themselves after a wait', () async {
      outbox.retryDelay = const Duration(milliseconds: 20);
      online = false;
      rename('later');
      await settle();
      expect(sent, isEmpty);
      online = true;
      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(sent, ['later']);
      outbox.retryDelay = null;
    });

    test('nothing is queued while an example or a check is running', () async {
      final journal = openJournal();
      rename('preview');
      await settle();
      journal.rollback();
      expect(sent, isEmpty);
      expect(outbox.waiting, 0);
    });

    test('two kinds cannot share a name', () {
      expect(() => queued('t.rename', (String _) async {}), throwsStateError);
    });
  });

  group('cached resources', () {
    test('show the last value at the next start, also when loading fails', () async {
      final store = MemoryStore();
      await openStore(store);
      final first = resource(
        () async => ['a', 'b'],
        cache: 't.list',
        fromJson: (json) => (json! as List<Object?>).cast<String>(),
      );
      first();
      await settle();
      expect(first.data, ['a', 'b']);
      expect(store.read('cache.t.list'), '{"v":["a","b"]}');
      first.dispose();

      await openStore(MemoryStore(store.contents));
      final next = resource<List<String>>(
        () async => throw StateError('no connection'),
        cache: 't.list',
        fromJson: (json) => (json! as List<Object?>).cast<String>(),
      );
      // The kept value is there on the very first read.
      expect(next().data, ['a', 'b']);
      expect(next().isLoading, true);
      await settle();
      expect(next(), isA<Failed<List<String>>>());
      expect(next.data, ['a', 'b']);
      next.dispose();
    });

    test('local changes are kept too', () async {
      final store = MemoryStore();
      await openStore(store);
      final numbers = resource(() async => 1, cache: 't.number');
      numbers();
      await settle();
      numbers.mutate((n) => n + 41);
      expect(store.read('cache.t.number'), '{"v":42}');
      numbers.dispose();
    });

    test('keep local changes while writes wait, then load again', () async {
      var server = ['a'];
      final list = resource(
        () async => server,
        cache: 't.sync',
        fromJson: (json) => (json! as List<Object?>).cast<String>(),
      );
      list();
      await settle();

      online = false;
      list.mutate((all) => [...all, 'b']);
      rename('b');
      await settle();
      // The server does not know about b yet; a reload must not drop it.
      await list.reload();
      await settle();
      expect(list.data, ['a', 'b']);

      online = true;
      server = ['a', 'b', 'c'];
      await outbox.flush();
      await settle();
      expect(list.data, ['a', 'b', 'c']);
      list.dispose();
    });

    test('a resource without a cache keeps nothing', () async {
      final store = MemoryStore();
      await openStore(store);
      final plain = resource(() async => 7);
      plain();
      await settle();
      expect(store.contents.keys.where((k) => k.startsWith('cache.')), isEmpty);
      plain.dispose();
    });
  });
}
