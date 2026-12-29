// The app's logic, tested without drawing anything. The files under test
// import only `package:featherline/core.dart`.
import 'dart:convert';
import 'dart:io';

import 'package:featherline/core.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lib/github/client.dart' as api;
import '../lib/github/models.dart';
import '../lib/github/sample_server.dart';
import '../lib/inbox/inbox.dart';
import '../lib/issues/issues.dart';
import '../lib/links.dart';
import '../lib/repos/repos.dart';
import '../lib/session/session.dart';
import '../lib/texts.dart';

Future<void> settle() async {
  for (var i = 0; i < 10; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

Object? fixture(String name) {
  final String here = File('test/fixtures/$name').existsSync()
      ? 'test/fixtures'
      : 'examples/triage/test/fixtures';
  return jsonDecode(File('$here/$name').readAsStringSync());
}

void main() {
  final shown = <Effect>[];

  /// Stands in for a screen that shows [things].
  void show(void Function() things) => shown.add(effect(things));

  setUp(() async {
    api.github.use(sample.answer);
    resetSampleServer();
    await openStore(MemoryStore());
    await openSecretStore(MemoryStore());
    outbox.retryDelay = null;
    signOut();
    outbox.reset();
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

  group('real responses', () {
    test(
      'issues, as GitHub sent them, read into the app\'s types and back',
      () {
        final List<Issue> issues = issueShape.list.fromJson(
          fixture('issues_page.json'),
        );
        expect(issues.length, 3);
        expect(issues.every((i) => i.isPull), true);
        expect(issues.first.author, 'romatroskin');
        expect(
          issues.first.authorAvatar,
          startsWith('https://avatars.githubusercontent.com/'),
        );
        expect(issues.first.createdAt.isBefore(DateTime.now()), true);
        for (final Issue issue in issues) {
          expect(issueShape.problemWith(issue), null);
        }
        final Issue one = issueShape.fromJson(fixture('issue.json'));
        expect(one.number, 31);
        expect(one.body, contains('hot reload'));
      },
    );

    test('a repository, as GitHub sent it', () {
      final Repo repo = repoShape.fromJson(fixture('repo.json'));
      expect(repo.ref, const RepoRef('romatroskin', 'featherline'));
      expect(repo.language, 'Dart');
      expect(repo.private, true);
      expect(repo.description, null);
      expect(repoShape.problemWith(repo), null);
    });
  });

  group('session', () {
    test('a token GitHub refuses signs nobody in and says why', () async {
      tokenField.set('not-the-token');
      expect(await signInForm.submit(), false);
      expect(session.isOpen, false);
      expect(signInProblem(), 'GitHub did not accept that token.');
    });

    test('without a connection the reason is different', () async {
      sample.reachable = false;
      tokenField.set(sampleToken);
      expect(await signInForm.submit(), false);
      expect(signInProblem(), 'No connection. Try again in a moment.');
    });

    test('nothing is asked of GitHub before signing in', () async {
      show(() {
        threads();
        repos();
        account();
      });
      await settle();
      expect(sample.calls, isEmpty);
      await signIn();
      expect(account.data!.login, 'ana-dev');
      expect(
        sample.calls,
        containsAll(['GET /user', 'GET /notifications', 'GET /user/repos']),
      );
    });

    test('signing out forgets the user, on screen and on the device', () async {
      final store = MemoryStore();
      await openStore(store);
      show(() {
        threads();
        repos();
      });
      await signIn();
      repoFilter.set('feather');
      expect(store.read('cache.threads'), isNotNull);
      expect(store.read('cache.repos'), isNotNull);
      expect(store.read('cache.account'), isNotNull);

      signOut();
      await settle();
      expect(session.isOpen, false);
      expect(threads.peek().hasData, false);
      expect(repos.peek().hasData, false);
      expect(repoFilter(), '');
      expect(store.read('cache.threads'), null);
      expect(store.read('cache.repos'), null);
      expect(store.read('cache.account'), null);
    });
  });

  group('inbox', () {
    test('loads a page, then the next, and counts what is unread', () async {
      show(() => threads());
      await signIn();
      expect(threads.data!.length, 3);
      expect(threads.hasMore, true);
      expect(unreadCount(), 2);
      await threads.loadMore();
      expect(threads.data!.length, 5);
      expect(threads.hasMore, false);
      unreadOnly.set(true);
      expect(shownThreads().map((t) => t.id), ['t1', 't2']);
    });

    test('a notification knows which issue it is about', () async {
      show(() => threads());
      await signIn();
      await threads.loadMore();
      final Map<String, Thread> byId = {
        for (final Thread t in threads.data!) t.id: t,
      };
      expect(
        byId['t1']!.issue,
        const IssueRef(RepoRef('puffpuff', 'featherline'), 128),
      );
      expect(
        byId['t2']!.issue,
        const IssueRef(RepoRef('puffpuff', 'featherline'), 126),
      );
      // A release is not something this app opens.
      expect(byId['t4']!.issue, null);
    });

    test(
      'marking as read without a connection waits, then reaches GitHub',
      () async {
        show(() => threads());
        await signIn();
        sample.reachable = false;
        markRead(threads.data!.first);
        await settle();
        expect(threads.data!.first.unread, false);
        expect(unreadCount(), 1);
        expect(outbox.waiting, 1);
        expect(sample.calls.where((c) => c.startsWith('PATCH')), isEmpty);

        sample.reachable = true;
        await outbox.flush();
        await settle();
        expect(outbox.waiting, 0);
        expect(sample.calls, contains('PATCH /notifications/threads/t1'));
      },
    );
  });

  group('repositories', () {
    test('the filter narrows by name and description', () async {
      show(() => repos());
      await signIn();
      expect(shownRepos().length, 5);
      repoFilter.set('private notes');
      expect(shownRepos().map((r) => r.name), ['notes']);
      repoFilter.set('PLUME');
      expect(shownRepos().map((r) => r.name), ['plume']);
    });

    test('the issues of a repository follow the chosen filter', () async {
      await signIn();
      final issues = RepoIssues(const RepoRef('puffpuff', 'featherline'));
      show(() => issues.list());
      await settle();
      expect(issues.list.data!.map((i) => i.number), [128, 127, 126, 121]);
      expect(issues.list.data![2].isPull, true);
      issues.filter.set(IssueFilter.closed);
      await settle();
      expect(issues.list.data!.map((i) => i.number), [119]);
      issues.dispose();
    });

    test('what was saved for one filter is not shown for another', () async {
      await signIn();
      final first = RepoIssues(const RepoRef('puffpuff', 'featherline'));
      first.filter.set(IssueFilter.closed);
      show(() => first.list());
      await settle();
      expect(first.list.data!.map((i) => i.number), [119]);
      first.dispose();

      // The screen is opened again: it starts on open issues, and before the
      // answer arrives it must not show the closed ones saved a moment ago.
      final again = RepoIssues(const RepoRef('puffpuff', 'featherline'));
      show(() => again.list());
      expect(again.list.peek().data ?? const <Issue>[], isEmpty);
      await settle();
      expect(again.list.data!.map((i) => i.number), [128, 127, 126, 121]);
      again.dispose();
    });
  });

  group('searching the issues of a repository', () {
    const featherline = RepoRef('puffpuff', 'featherline');

    List<int> found(RepoIssues issues) => [
      for (final i in issues.list.data!)
        if (issues.matches(i)) i.number,
    ];

    test(
      'only titles that contain the text are left, whatever the capitals',
      () async {
        await signIn();
        final issues = RepoIssues(featherline);
        show(() => issues.list());
        await settle();
        expect(found(issues), [128, 127, 126, 121]);
        issues.search.set('  DATE ');
        expect(found(issues), [127]);
        issues.search.set('');
        expect(found(issues), [128, 127, 126, 121]);
        issues.dispose();
      },
    );

    test('the text and the chosen filter both narrow the list', () async {
      await signIn();
      final issues = RepoIssues(featherline);
      show(() => issues.list());
      issues.search.set('in');
      await settle();
      expect(found(issues), [128]);
      issues.filter.set(IssueFilter.closed);
      await settle();
      expect(issues.search(), 'in');
      expect(found(issues), [119]);
      issues.dispose();
    });

    test(
      'a search that finds nothing is told from a repository without issues',
      () async {
        await signIn();
        final issues = RepoIssues(featherline);
        show(() => issues.list());
        await settle();
        expect(issues.nothingFound, false);
        issues.search.set('zebra');
        expect(issues.nothingFound, true);
        // Only spaces is not a search.
        issues.search.set('  ');
        expect(issues.nothingFound, false);
        // Without issues there is nothing to search, so the usual words stay.
        issues.search.set('zebra');
        issues.list.mutate((all) => const <Issue>[]);
        expect(issues.nothingFound, false);
        issues.dispose();
      },
    );
  });

  test('a search that finds nothing in the loaded issues can find it in older ones', () async {
    await signIn();
    final all = sampleIssuesJson.where((i) => i['state'] == 'open').toList();
    final paged = stub({
      'GET /repos/:owner/:repo/issues': (call) => call.query('page') == '2'
          ? all.sublist(2)
          : Reply(200, all.sublist(0, 2), const {
              'link': '<https://api.github.com/repos/puffpuff/featherline/issues?page=2>; rel="next"',
            }),
    });
    api.github.use(paged.answer);
    final issues = RepoIssues(const RepoRef('puffpuff', 'featherline'));
    show(() => issues.list());
    await settle();
    issues.search.set('outbox');
    expect(issues.nothingFound, true);
    await issues.list.loadMore();
    expect(issues.nothingFound, false);
    issues.search.set('zebra');
    expect(issues.nothingFound, true);
    issues.dispose();
  });

  group('a star', () {
    const featherline = RepoRef('puffpuff', 'featherline');
    const plume = RepoRef('puffpuff', 'plume');

    int starsOf(RepoRef ref) =>
        repos.data!.firstWhere((r) => r.ref == ref).stars;

    test('a repository knows whether the user starred it', () async {
      await signIn();
      final not = RepoStar(featherline);
      final yes = RepoStar(plume);
      show(() {
        not.starred();
        yes.starred();
      });
      // Not known yet, so there is nothing to change.
      not.toggle();
      expect(not.starred.peek().hasData, false);
      await settle();
      expect(not.starred.data, false);
      expect(yes.starred.data, true);
      expect(outbox.waiting, 0);
      not.dispose();
      yes.dispose();
    });

    test('starring shows at once, in the list too, and is sent', () async {
      show(() => repos());
      await signIn();
      final star = RepoStar(featherline);
      show(() => star.starred());
      await settle();
      expect(starsOf(featherline), 1280);

      star.toggle();
      expect(star.starred.data, true);
      expect(starsOf(featherline), 1281);
      await settle();
      expect(outbox.waiting, 0);
      expect(sample.calls, contains('PUT /user/starred/puffpuff/featherline'));
      // Asked again after sending, GitHub agrees.
      expect(
        sample.calls
            .where((c) => c == 'GET /user/starred/puffpuff/featherline')
            .length,
        2,
      );
      expect(star.starred.data, true);
      expect(starsOf(featherline), 1281);

      star.toggle();
      expect(star.starred.data, false);
      expect(starsOf(featherline), 1280);
      await settle();
      expect(
        sample.calls,
        contains('DELETE /user/starred/puffpuff/featherline'),
      );
      expect(star.starred.data, false);
      expect(starsOf(featherline), 1280);
      star.dispose();
    });

    test('a star given without a connection waits, is still shown on coming back, then reaches GitHub', () async {
      show(() => repos());
      await signIn();
      final star = RepoStar(featherline);
      show(() => star.starred());
      await settle();
      sample.reachable = false;
      star.toggle();
      await settle();
      expect(star.starred.data, true);
      expect(starsOf(featherline), 1281);
      expect(outbox.waiting, 1);
      expect(sample.calls.where((c) => c.startsWith('PUT')), isEmpty);
      star.dispose();

      // The screen is opened again, still without a connection.
      final again = RepoStar(featherline);
      show(() => again.starred());
      await settle();
      expect(again.starred.data, true);

      sample.reachable = true;
      await outbox.flush();
      await settle();
      expect(outbox.waiting, 0);
      expect(sample.calls, contains('PUT /user/starred/puffpuff/featherline'));
      expect(again.starred.data, true);
      expect(starsOf(featherline), 1281);
      again.dispose();
    });

    test('changes of mind made without a connection end as one request, for the last of them', () async {
      await signIn();
      final star = RepoStar(plume);
      show(() => star.starred());
      await settle();
      sample.reachable = false;
      star.toggle();
      star.toggle();
      star.toggle();
      await settle();
      expect(star.starred.data, false);
      // Each newer change took the place of the one waiting before it.
      expect(outbox.waiting, 1);

      sample.reachable = true;
      await outbox.flush();
      await settle();
      expect(
        sample.calls.where(
          (c) => c.contains('/user/starred/') && !c.startsWith('GET'),
        ),
        ['DELETE /user/starred/puffpuff/plume'],
      );
      expect(star.starred.data, false);
      star.dispose();
    });

    test(
      'a star GitHub refuses is set aside, and what is shown goes back',
      () async {
        await signIn();
        // Not among the samples: the stand-in answers 404, as GitHub does for a
        // repository that is not there.
        final star = RepoStar(const RepoRef('nobody', 'nothing'));
        show(() => star.starred());
        await settle();
        expect(star.starred.data, false);
        star.toggle();
        expect(star.starred.data, true);
        await settle();
        expect(outbox.waiting, 0);
        expect(outbox.failed.single.error, 'Not Found');
        expect(star.starred.data, false);
        star.dispose();
      },
    );

    test('a star waiting when the user signs out is never sent', () async {
      await signIn();
      final star = RepoStar(featherline);
      show(() => star.starred());
      await settle();
      sample.reachable = false;
      star.toggle();
      await settle();
      signOut();
      await settle();
      sample.reachable = true;
      await outbox.flush();
      expect(sample.calls.where((c) => c.startsWith('PUT')), isEmpty);
      star.dispose();
    });

    test('a change of star is saved and read back as it was', () {
      const change = StarChange('puffpuff', 'featherline', true);
      expect(starChangeShape.problemWith(change), null);
      expect(
        starChangeShape.fromJson(starChangeShape.toJson(change)).ref,
        featherline,
      );
    });
  });

  test(
    'a moment is today, yesterday or earlier, by the calendar and not by hours',
    () {
      final now = DateTime(2026, 12, 25, 0, 30);
      expect(dayOf(DateTime(2026, 12, 25, 0, 5), now: now), 'Today');
      // Under an hour ago, but on the day before.
      expect(dayOf(DateTime(2026, 12, 24, 23, 50), now: now), 'Yesterday');
      expect(dayOf(DateTime(2026, 12, 23, 12), now: now), 'Earlier');
      // A clock that is ahead does not make a section of its own.
      expect(dayOf(DateTime(2026, 12, 26), now: now), 'Today');
    },
  );

  group('links', () {
    test('a link to an issue or a pull request leads to it in the app', () {
      expect(
        issueInLink('https://github.com/puffpuff/featherline/issues/119'),
        const IssueRef(RepoRef('puffpuff', 'featherline'), 119),
      );
      expect(
        issueInLink('https://github.com/a/b/pull/7#issuecomment-1'),
        const IssueRef(RepoRef('a', 'b'), 7),
      );
      expect(
        issueInLink('https://github.com/a/b/pull/7/files'),
        const IssueRef(RepoRef('a', 'b'), 7),
      );
    });

    test('any other link does not', () {
      expect(issueInLink('https://github.com/puffpuff/featherline'), null);
      expect(issueInLink('https://featherline.puffpuff.dev/focus'), null);
      expect(issueInLink('https://example.com/github.com/a/b/issues/1'), null);
      expect(issueInLink('mailto:me@x.dev'), null);
    });

    test('the sample texts read as markdown', () {
      final body = sampleIssuesJson.first['body']! as String;
      final kinds = parseMarkdown(body).map((b) => b.runtimeType).toSet();
      expect(
        kinds,
        containsAll(<Type>[MdHeading, MdParagraph, MdList, MdCode]),
      );
      expect(
        plainText(body),
        startsWith('What happens Switching the keyboard'),
      );
    });
  });

  group('an issue', () {
    const ref = IssueRef(RepoRef('puffpuff', 'featherline'), 128);

    test('loads with its labels and comments', () async {
      await signIn();
      final thread = IssueThread(ref);
      show(() {
        thread.issue();
        thread.comments();
      });
      await settle();
      expect(thread.issue.data!.title, startsWith('Input loses focus'));
      expect(thread.issue.data!.labels.map((l) => l.name), ['bug', 'input']);
      expect(thread.comments.data!.map((c) => c.author), ['mika', 'ana-dev']);
      thread.dispose();
    });

    test(
      'a comment written without a connection shows at once and is sent later',
      () async {
        show(() => account());
        await signIn();
        final thread = IssueThread(ref);
        show(() => thread.comments());
        await settle();
        sample.reachable = false;
        thread.draft.set('  Fixed in the next release.  ');
        thread.send(account.data!);
        await settle();
        final Comment mine = thread.comments.data!.last;
        expect(mine.body, 'Fixed in the next release.');
        expect(mine.author, 'ana-dev');
        expect(mine.waiting, true);
        expect(thread.draft(), '');
        expect(waitingComments(), 1);

        sample.reachable = true;
        await outbox.flush();
        await settle();
        expect(waitingComments(), 0);
        expect(
          sample.calls,
          contains('POST /repos/puffpuff/featherline/issues/128/comments'),
        );
        thread.dispose();
      },
    );

    test('an empty comment is not sent', () async {
      show(() => account());
      await signIn();
      final thread = IssueThread(ref);
      show(() => thread.comments());
      await settle();
      thread.draft.set('   ');
      thread.send(account.data!);
      expect(thread.comments.data!.length, 2);
      expect(outbox.waiting, 0);
      thread.dispose();
    });

    test('a comment waiting when the user signs out is never sent', () async {
      show(() => account());
      await signIn();
      final thread = IssueThread(ref);
      show(() => thread.comments());
      await settle();
      sample.reachable = false;
      thread.draft.set('Written by the first user');
      thread.send(account.data!);
      await settle();
      signOut();
      await settle();
      sample.reachable = true;
      await outbox.flush();
      expect(sample.calls.where((c) => c.startsWith('POST')), isEmpty);
      thread.dispose();
    });
  });
}
