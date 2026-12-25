import 'package:featherline/core.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> settle() async {
  for (var i = 0; i < 5; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  test('resetAll puts state, saved state and secrets back to their first value', () async {
    final store = MemoryStore();
    final vault = MemoryStore();
    await openStore(store);
    await openSecretStore(vault);
    final filter = state('all');
    final theme = stored('r.theme', 'system');
    final token = secret('r.token');
    final name = field('', [required()]);
    filter.set('open');
    theme.set('dark');
    token.set('abc');
    name.set('Ana');
    expect(store.read('r.theme'), '"dark"');

    resetAll([filter, theme, token, name]);
    expect(filter(), 'all');
    expect(theme(), 'system');
    expect(token(), null);
    expect(name(), '');
    expect(store.read('r.theme'), null);
    expect(vault.read('r.token'), null);
  });

  test('a reset resource drops its data, forgets its cache and fetches again when shown', () async {
    final store = MemoryStore();
    await openStore(store);
    var user = 'ana';
    var fetches = 0;
    final profile = resource(() async {
      fetches++;
      return 'profile of $user';
    }, cache: 'r.profile');
    final seen = <String?>[];
    final watching = effect(() => seen.add(profile().data));
    await settle();
    expect(profile.data, 'profile of ana');
    expect(store.read('cache.r.profile'), isNotNull);

    user = 'leo';
    resetAll([profile]);
    // Nothing of the previous user is left, on screen or on the device.
    expect(profile.peek().hasData, false);
    await settle();
    expect(profile.data, 'profile of leo');
    expect(fetches, 2);
    expect(seen, [null, 'profile of ana', null, 'profile of leo']);
    watching.dispose();
    profile.dispose();
  });

  test('a reset resource nobody is showing waits until it is read', () async {
    await openStore(MemoryStore());
    var fetches = 0;
    final quiet = resource(() async => ++fetches);
    resetAll([quiet]);
    await settle();
    expect(fetches, 0);
    quiet();
    await settle();
    expect(quiet.data, 1);
    quiet.dispose();
  });

  test('a reset paged list starts over', () async {
    var owner = 'a';
    final items = paged<String, int>((cursor) async {
      final int page = cursor ?? 0;
      return Chunk(['$owner$page'], next: page < 1 ? page + 1 : null);
    });
    final watching = effect(() => items());
    await settle();
    await items.loadMore();
    expect(items.data, ['a0', 'a1']);
    owner = 'b';
    resetAll([items]);
    expect(items.peek().hasData, false);
    await settle();
    expect(items.data, ['b0']);
    watching.dispose();
  });

  test('forms and the outbox reset too, and anything else is refused', () async {
    await openStore(MemoryStore());
    outbox.retryDelay = null;
    final title = field('', [required()]);
    final entry = form([title], submit: () async => throw StateError('nope'));
    title.set('x');
    await entry.submit();
    expect(entry.submitError, isNotNull);
    final send = queued('r.send', (String s) async => throw StateError('offline'));
    send('waiting');
    await settle();
    expect(outbox.waiting, 1);

    resetAll([entry, outbox]);
    expect(title(), '');
    expect(entry.submitError, null);
    expect(outbox.waiting, 0);

    expect(() => resetAll(['a string']), throwsArgumentError);
  });
}
