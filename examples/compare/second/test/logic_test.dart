// What the feature must do, tested without drawing anything. The same
// list of behaviours is tested on the other side of the comparison.
import 'package:featherline/core.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lib/github/client.dart';
import '../lib/github/models.dart';
import '../lib/github/stand_in.dart';
import '../lib/repos/repos.dart';
import '../lib/session/session.dart';

/// Lets answers arrive.
Future<void> settle() async {
  for (var i = 0; i < 10; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

final shown = <Effect>[];

/// Stands in for a screen that shows what [read] reads.
void show(void Function() read) => shown.add(effect(read));

void main() {
  late MemoryStore device;
  late MemoryStore keychain;

  /// A path that cannot be reached while the rest can.
  String? unreachablePath;

  /// True answers every call with 401.
  var rejectsEveryone = false;

  setUp(() async {
    unreachablePath = null;
    rejectsEveryone = false;
    sample.reachable = true;
    sample.calls.clear();
    server.use((request) async {
      if (request.url.path == unreachablePath) {
        throw const Offline();
      }
      return rejectsEveryone ? const Reply(401, {'message': 'Bad credentials'}) : await sampleAnswer(request);
    });
    device = MemoryStore();
    keychain = MemoryStore();
    await openStore(device);
    await openSecretStore(keychain);
    signOut();
    signInForm.reset();
    // Stands in for a screen that shows the list.
    show(() => repos());
  });

  tearDown(() {
    for (final e in shown) {
      e.dispose();
    }
    shown.clear();
  });

  Future<void> signIn() async {
    tokenField.set(sampleToken);
    await signInForm.submit();
    await settle();
  }

  List<Repo> items() => repos.data ?? const [];

  test('nothing is asked of the server before signing in', () async {
    await settle();
    expect(sample.calls, isEmpty);
    expect(items(), isEmpty);
  });

  test('a token GitHub does not accept is not kept, and the user is told', () async {
    tokenField.set('wrong');
    await signInForm.submit();
    expect(signInProblem(), 'The token was not accepted');
    expect(token(), null);
  });

  test('without a connection, signing in says so', () async {
    sample.reachable = false;
    tokenField.set(sampleToken);
    await signInForm.submit();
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
    filter.set('Feather');
    expect(shownRepos().map((r) => r.name), ['featherline']);
  });

  test('a failed first load can be tried again', () async {
    // Signing in works, but the list cannot be reached.
    unreachablePath = '/user/repos';
    await signIn();
    expect(repos.error, isA<Offline>());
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
    sample.reachable = false;
    repos.dispose();
    await openStore(device);
    await openSecretStore(keychain);
    show(() => repos());
    await settle();
    expect(items().length, 30);
  });

  test('one repository loads by its path, and a missing one fails', () async {
    await signIn();
    final plume = repoAt('puffpuff/plume');
    final nothing = repoAt('puffpuff/nothing');
    show(() => plume());
    show(() => nothing());
    await settle();
    expect(plume.data!.stars, 311);
    expect(nothing.error, isA<ServerError>().having((e) => e.status, 'status', 404));
    plume.dispose();
    nothing.dispose();
  });

  test('signing out forgets the token, the list and what was kept on the device', () async {
    await signIn();
    filter.set('x');
    signOut();
    await settle();
    expect(token(), null);
    expect(items(), isEmpty);
    expect(filter(), '');
    expect(device.read('cache.repos'), null);
  });

  test('an answer of 401 signs the user out', () async {
    await signIn();
    rejectsEveryone = true;
    await repos.reload();
    await Future<void>.delayed(Duration.zero);
    expect(token(), null);
  });
}
