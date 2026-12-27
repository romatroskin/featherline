// What the feature must do, tested without drawing anything. The same
// list of behaviours is tested on the other side of the comparison.
import 'package:featherline/core.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lib/github/client.dart';
import '../lib/github/models.dart';
import '../lib/github/sample_server.dart';
import '../lib/repos/repos.dart';
import '../lib/session/session.dart';

/// Lets the stand-in answer and what follows from it happen.
Future<void> settle() async {
  for (var i = 0; i < 10; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  late MemoryStore device;
  late MemoryStore keychain;
  final shown = <Effect>[];

  /// Stands in for a screen that shows [things].
  void show(void Function() things) => shown.add(effect(things));

  setUp(() async {
    github.use(answer);
    resetSampleServer();
    device = MemoryStore();
    keychain = MemoryStore();
    await openStore(device);
    await openSecretStore(keychain);
    signOut();
    signInForm.reset();
    // Stands in for a screen that shows the list.
    show(() => repos());
    await settle();
  });

  tearDown(() {
    for (final Effect e in shown) {
      e.dispose();
    }
    shown.clear();
  });

  Future<bool> trySignIn(String candidate) {
    tokenField.set(candidate);
    return signInForm.submit();
  }

  Future<void> signIn() async {
    expect(await trySignIn(sampleToken), true);
    await settle();
  }

  List<Repo> items() => repos.peek().data ?? const <Repo>[];

  test('nothing is asked of the server before signing in', () async {
    expect(sample.calls, isEmpty);
    expect(items(), isEmpty);
  });

  test('a token GitHub does not accept is not kept, and the user is told', () async {
    expect(await trySignIn('wrong'), false);
    expect(signInProblem(), 'The token was not accepted');
    expect(token(), null);
  });

  test('without a connection, signing in says so', () async {
    sample.reachable = false;
    expect(await trySignIn(sampleToken), false);
    expect(signInProblem(), 'No connection');
  });

  test('signing in loads the first page', () async {
    await signIn();
    expect(items().length, 30);
    expect(items().first.name, 'featherline');
    expect(items().first.owner, 'puffpuff');
    expect(repos.hasMore, true);
  });

  test('the next page adds the rest, and then there is no more', () async {
    await signIn();
    await repos.loadMore();
    expect(items().length, 40);
    expect(repos.hasMore, false);
  });

  test('the filter narrows by name', () async {
    await signIn();
    repoFilter.set('Feather');
    expect(shownRepos().map((r) => r.name), ['featherline']);
  });

  test('a failed first load can be tried again', () async {
    // Signing in works, but the list cannot be reached.
    unreachablePath = '/user/repos';
    await signIn();
    expect(repos.peek().error, isA<Offline>());
    expect(repos.peek(), isA<Failed<List<Repo>>>());
    unreachablePath = null;
    await repos.reload();
    expect(items().length, 30);
  });

  test('what was loaded is kept on the device and stays on screen when a refresh fails', () async {
    await signIn();
    expect(device.read('cache.repos'), isNotNull);
    sample.reachable = false;
    await repos.reload();
    expect(items().length, 30);
  });

  test('what was loaded shows at the next start, also without a connection', () async {
    await signIn();
    final nextDevice = MemoryStore(device.contents);
    final nextKeychain = MemoryStore(keychain.contents);
    // The app closes: nothing is held in memory any more.
    await openSecretStore(MemoryStore());
    await openStore(MemoryStore());
    repos.dispose();
    await settle();
    expect(items(), isEmpty);
    // It starts again on the same device, without a connection.
    sample.reachable = false;
    await openStore(nextDevice);
    await openSecretStore(nextKeychain);
    show(() => repos());
    await settle();
    expect(items().length, 30);
  });

  test('one repository loads by its path, and a missing one fails', () async {
    await signIn();
    final Resource<Repo> plume = repoAt('puffpuff/plume');
    final Resource<Repo> nothing = repoAt('puffpuff/nothing');
    show(() {
      plume();
      nothing();
    });
    await settle();
    expect(plume.peek().data!.stars, 311);
    expect(nothing.peek().error, isA<ServerError>().having((e) => e.status, 'status', 404));
    plume.dispose();
    nothing.dispose();
  });

  test('signing out forgets the token, the list and what was kept on the device', () async {
    await signIn();
    repoFilter.set('x');
    signOut();
    await settle();
    expect(token(), null);
    expect(items(), isEmpty);
    expect(repoFilter(), '');
    expect(device.read('cache.repos'), null);
  });

  test('an answer of 401 signs the user out', () async {
    await signIn();
    rejectsEveryone = true;
    await repos.reload();
    await settle();
    expect(token(), null);
  });
}
