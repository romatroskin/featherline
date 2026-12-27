// What the feature must do, tested without drawing anything. The same
// list of behaviours is tested on the other side of the comparison.
import 'package:compare_migrated/api.dart';
import 'package:compare_migrated/auth.dart';
import 'package:compare_migrated/repos.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_github.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeGitHub github;
  late SharedPreferences preferences;
  late ProviderContainer container;

  ProviderContainer start() {
    final started = ProviderContainer.test(
      // Failures are reported at once here instead of being tried again.
      retry: (_, _) => null,
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
        httpClientAdapterProvider.overrideWithValue(github),
      ],
    );
    // Stands in for a screen that shows the list.
    started.listen(reposProvider, (_, _) {});
    return started;
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    preferences = await SharedPreferences.getInstance();
    github = FakeGitHub();
    container = start();
    await container.read(authProvider.future);
  });

  Future<void> signIn() async {
    await container.read(authProvider.notifier).signIn(sampleToken);
    await container.read(reposProvider.future);
  }

  ReposState repos() => container.read(reposProvider).value!;

  test('nothing is asked of the server before signing in', () async {
    await container.read(reposProvider.future);
    expect(github.calls, isEmpty);
    expect(repos().items, isEmpty);
  });

  test('a token GitHub does not accept is not kept, and the user is told', () async {
    Object? problem;
    try {
      await container.read(authProvider.notifier).signIn('wrong');
    } on Object catch (error) {
      problem = error;
    }
    expect(signInProblem(problem!), 'The token was not accepted');
    expect(container.read(authProvider).value, null);
  });

  test('without a connection, signing in says so', () async {
    github.reachable = false;
    Object? problem;
    try {
      await container.read(authProvider.notifier).signIn(sampleToken);
    } on Object catch (error) {
      problem = error;
    }
    expect(signInProblem(problem!), 'No connection');
  });

  test('signing in loads the first page', () async {
    await signIn();
    expect(repos().items.length, 30);
    expect(repos().items.first.name, 'featherline');
    expect(repos().items.first.owner, 'puffpuff');
    expect(repos().hasMore, true);
  });

  test('the next page adds the rest, and then there is no more', () async {
    await signIn();
    await container.read(reposProvider.notifier).loadMore();
    expect(repos().items.length, 40);
    expect(repos().hasMore, false);
  });

  test('the filter narrows by name', () async {
    await signIn();
    container.read(filterProvider.notifier).set('Feather');
    expect(container.read(shownReposProvider).map((r) => r.name), ['featherline']);
  });

  test('a failed first load can be tried again', () async {
    // Signing in works, but the list cannot be reached.
    github.unreachablePath = '/user/repos';
    await container.read(authProvider.notifier).signIn(sampleToken);
    await expectLater(container.read(reposProvider.future), throwsA(predicate(isOffline)));
    expect(container.read(reposProvider).hasError, true);
    github.unreachablePath = null;
    container.invalidate(reposProvider);
    await container.read(reposProvider.future);
    expect(repos().items.length, 30);
  });

  test('what was loaded is kept on the device and stays on screen when a refresh fails', () async {
    await signIn();
    expect(preferences.getString('cache.repos'), isNotNull);
    github.reachable = false;
    await container.read(reposProvider.notifier).refresh();
    expect(repos().items.length, 30);
  });

  test('what was loaded shows at the next start, also without a connection', () async {
    await signIn();
    FlutterSecureStorage.setMockInitialValues({'token': sampleToken});
    github.reachable = false;
    final next = start();
    await next.read(authProvider.future);
    await next.read(reposProvider.future);
    expect(next.read(reposProvider).value!.items.length, 30);
  });

  test('one repository loads by its path, and a missing one fails', () async {
    await signIn();
    container.listen(repoProvider('puffpuff/plume'), (_, _) {});
    container.listen(repoProvider('puffpuff/nothing'), (_, _) {});
    expect((await container.read(repoProvider('puffpuff/plume').future)).stars, 311);
    await expectLater(
      container.read(repoProvider('puffpuff/nothing').future),
      throwsA(isA<DioException>().having((e) => e.response?.statusCode, 'status', 404)),
    );
  });

  test('signing out forgets the token, the list and what was kept on the device', () async {
    await signIn();
    container.read(filterProvider.notifier).set('x');
    await container.read(authProvider.notifier).signOut();
    await container.read(reposProvider.future);
    expect(container.read(authProvider).value, null);
    expect(repos().items, isEmpty);
    expect(container.read(filterProvider), '');
    expect(preferences.getString('cache.repos'), null);
  });

  test('an answer of 401 signs the user out', () async {
    await signIn();
    github.rejectsEveryone = true;
    await container.read(reposProvider.notifier).refresh();
    await Future<void>.delayed(Duration.zero);
    expect(container.read(authProvider).value, null);
  });
}
