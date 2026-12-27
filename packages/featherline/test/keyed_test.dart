import 'package:featherline/core.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> settle() async {
  for (var i = 0; i < 6; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  late MemoryStore store;

  setUp(() async {
    store = MemoryStore();
    await openStore(store);
    await openSecretStore(MemoryStore());
  });

  /// Shows a resource, as a screen would, until told to stop.
  Effect show(Resource<Object?> resource) => effect(resource.call);

  test('one resource per key, made on demand and the same one when asked again', () async {
    final fetched = <String>[];
    final userAt = resources<String, String>((String login) async {
      fetched.add(login);
      return 'profile of $login';
    });
    addTearDown(userAt.dispose);

    final ana = userAt('ana');
    final shownAna = show(ana);
    await settle();
    expect(ana.data, 'profile of ana');
    expect(identical(userAt('ana'), ana), true);

    final shownBo = show(userAt('bo'));
    await settle();
    expect(userAt('bo').data, 'profile of bo');
    expect(fetched, ['ana', 'bo']);
    expect(userAt.length, 2);
    shownAna.dispose();
    shownBo.dispose();
  });

  test('nothing is fetched for a key until something shows it', () async {
    var fetches = 0;
    final userAt = resources<String, String>((String login) async {
      fetches++;
      return login;
    });
    addTearDown(userAt.dispose);
    userAt('ana');
    userAt('bo');
    await settle();
    expect(fetches, 0);
  });

  test('keeps the most recently used, and lets go of the one used longest ago', () async {
    final userAt = resources<String, String>((String login) async => login, keep: 2);
    addTearDown(userAt.dispose);
    final ana = userAt('ana');
    userAt('bo');
    // Using ana again makes bo the oldest.
    userAt('ana');
    userAt('cy');
    expect(userAt.has('ana'), true);
    expect(userAt.has('bo'), false);
    expect(userAt.has('cy'), true);
    expect(userAt.length, 2);
    expect(identical(userAt('ana'), ana), true);
  });

  test('a key that was let go starts fresh when asked for again', () async {
    var fetches = 0;
    final userAt = resources<String, String>((String login) async => '$login ${++fetches}', keep: 1);
    addTearDown(userAt.dispose);
    final first = show(userAt('ana'));
    await settle();
    expect(userAt('ana').data, 'ana 1');
    first.dispose();

    userAt('bo');
    final again = show(userAt('ana'));
    await settle();
    expect(userAt('ana').data, 'ana 2');
    again.dispose();
  });

  test('with a cache each key is kept on the device, and dropped when it is let go', () async {
    final userAt = resources<String, String>((String login) async => 'profile of $login', keep: 2, cache: 'user');
    addTearDown(userAt.dispose);
    for (final String login in ['ana', 'bo']) {
      final shown = show(userAt(login));
      await settle();
      shown.dispose();
    }
    expect(store.read('cache.user.ana'), contains('profile of ana'));
    expect(store.read('cache.user.bo'), contains('profile of bo'));

    final shown = show(userAt('cy'));
    await settle();
    shown.dispose();
    expect(store.read('cache.user.ana'), null, reason: 'ana was used longest ago');
    expect(store.read('cache.user.bo'), isNotNull);
    expect(store.read('cache.user.cy'), isNotNull);
  });

  test('what was kept shows at the next start, before the answer arrives', () async {
    await openStore(MemoryStore({'cache.user.ana': '{"v":"kept profile"}'}));
    final userAt = resources<String, String>((String login) async => throw const Offline(), cache: 'user');
    addTearDown(userAt.dispose);
    final shown = show(userAt('ana'));
    await settle();
    expect(userAt('ana').data, 'kept profile');
    shown.dispose();
  });

  test('forget lets go of one key, and reset of all of them', () async {
    final userAt = resources<String, String>((String login) async => login, cache: 'user');
    addTearDown(userAt.dispose);
    for (final String login in ['ana', 'bo', 'cy']) {
      final shown = show(userAt(login));
      await settle();
      shown.dispose();
    }
    userAt.forget('bo');
    expect(userAt.has('bo'), false);
    expect(store.read('cache.user.bo'), null);
    expect(store.read('cache.user.ana'), isNotNull);

    resetAll([userAt]);
    expect(userAt.length, 0);
    expect(store.read('cache.user.ana'), null);
    expect(store.read('cache.user.cy'), null);
  });

  group('through the session', () {
    test('nothing is fetched while signed out, and signing out forgets every key, also on the device', () async {
      final who = state<String?>(null);
      final session = scope('keyed1', who.call);
      final fetched = <String>[];
      final repoAt = session.resources<String, String>((String path) async {
        fetched.add(path);
        return 'repo $path for ${session.key}';
      }, cache: 'keyed1.repo');

      var shown = show(repoAt('a/b'));
      await settle();
      expect(fetched, isEmpty);

      who.set('ana');
      await settle();
      expect(repoAt('a/b').data, 'repo a/b for ana');
      expect(activeStore.read('cache.keyed1.repo.a/b'), isNotNull);
      shown.dispose();

      who.set(null);
      await settle();
      expect(repoAt.length, 0);
      expect(activeStore.read('cache.keyed1.repo.a/b'), null);

      // The next person does not see the first one's data.
      who.set('bo');
      shown = show(repoAt('a/b'));
      await settle();
      expect(repoAt('a/b').data, 'repo a/b for bo');
      shown.dispose();
    });

    test('what a key saved in an earlier run is dropped at sign-out, though this run never asked for it', () async {
      final who = state<String?>('ana');
      final session = scope('keyed2', who.call);
      final repoAt = session.resources<String, String>((String path) async => path, cache: 'keyed2.repo');
      final shown = show(repoAt('a/b'));
      await settle();
      shown.dispose();
      final Map<String, String> saved = Map<String, String>.of(store.contents);
      expect(saved.keys, contains('cache.keyed2.repo.a/b'));

      // A new run, with what the last one left on the device.
      await openStore(MemoryStore(saved));
      final next = state<String?>('ana');
      final later = scope('keyed2', next.call);
      later.resources<String, String>((String path) async => path, cache: 'keyed2.repo');
      await settle();
      next.set(null);
      await settle();
      expect(activeStore.read('cache.keyed2.repo.a/b'), null);
    });
  });
}
