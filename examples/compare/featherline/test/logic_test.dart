// What the feature must do, tested without drawing anything. The same
// list of behaviours is tested on the other side of the comparison.
import 'package:featherline/core.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lib/logic.dart';
import '../lib/samples.dart';

Future<void> settle() async {
  for (var i = 0; i < 10; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  final shown = <Effect>[];
  late MemoryStore store;

  /// Stands in for a screen that shows [things].
  void show(void Function() things) => shown.add(effect(things));

  setUp(() async {
    github.use(sample.answer);
    sample.reachable = true;
    sample.calls.clear();
    store = MemoryStore();
    await openStore(store);
    await openSecretStore(MemoryStore());
    signOut();
    signInForm.reset();
    await settle();
  });

  tearDown(() {
    for (final Effect e in shown) {
      e.dispose();
    }
    shown.clear();
  });

  Future<void> signIn() async {
    tokenField.set(sampleToken);
    expect(await signInForm.submit(), true);
    await settle();
  }

  test('nothing is asked of the server before signing in', () async {
    show(() => repos());
    await settle();
    expect(sample.calls, isEmpty);
    expect(repos.data, null);
  });

  test('a token GitHub does not accept is not kept, and the user is told', () async {
    tokenField.set('wrong');
    expect(await signInForm.submit(), false);
    expect(signInProblem(), 'The token was not accepted');
    expect(session.isOpen, false);
  });

  test('without a connection, signing in says so', () async {
    sample.reachable = false;
    tokenField.set(sampleToken);
    expect(await signInForm.submit(), false);
    expect(signInProblem(), 'No connection');
  });

  test('signing in loads the first page', () async {
    show(() => repos());
    await signIn();
    expect(repos.data!.length, 30);
    expect(repos.data!.first.name, 'featherline');
    expect(repos.data!.first.owner, 'puffpuff');
    expect(repos.hasMore, true);
  });

  test('the next page adds the rest, and then there is no more', () async {
    show(() => repos());
    await signIn();
    await repos.loadMore();
    expect(repos.data!.length, 40);
    expect(repos.hasMore, false);
  });

  test('the filter narrows by name', () async {
    show(() => repos());
    await signIn();
    filter.set('Feather');
    expect(repos.data!.where(matchesFilter).map((r) => r.name), ['featherline']);
  });

  test('a failed first load can be tried again', () async {
    // Signing in works, but the list cannot be reached.
    github.use(
      (Request request) async => request.url.path == '/user/repos' ? throw const Offline() : sample.answer(request),
    );
    show(() => repos());
    await signIn();
    expect(repos.error, isA<Offline>());
    expect(repos.data, null);
    github.use(sample.answer);
    await repos.reload();
    expect(repos.data!.length, 30);
  });

  test('what was loaded is kept on the device and stays on screen when a refresh fails', () async {
    show(() => repos());
    await signIn();
    expect(store.read('cache.repos'), isNotNull);
    sample.reachable = false;
    await repos.reload();
    expect(repos.data!.length, 30);
  });

  test('one repository loads by its path, and a missing one fails', () async {
    await signIn();
    final found = repoAt('puffpuff/plume');
    final missing = repoAt('puffpuff/nothing');
    show(() => found());
    show(() => missing());
    await settle();
    expect(found.data!.stars, 311);
    expect(missing.error, isA<ServerError>());
    found.dispose();
    missing.dispose();
  });

  test('signing out forgets the token, the list and what was kept on the device', () async {
    show(() => repos());
    await signIn();
    filter.set('x');
    signOut();
    await settle();
    expect(session.isOpen, false);
    expect(repos.data, null);
    expect(filter(), '');
    expect(store.read('cache.repos'), null);
  });

  test('an answer of 401 signs the user out', () async {
    await signIn();
    show(() => repos());
    github.use((Request request) async => const Reply(401, {'message': 'Bad credentials'}));
    await repos.reload();
    await settle();
    expect(session.isOpen, false);
  });
}
