/// The calls the app makes to GitHub's REST API. Pure Dart: no UI is
/// imported here.
library;

import 'package:featherline/core.dart';

import '../session/session.dart';
import 'models.dart';

/// GitHub, with the signed-in user's token on every request.
final github = api(
  'https://api.github.com',
  headers: () => {
    'Accept': 'application/vnd.github+json',
    'X-GitHub-Api-Version': '2022-11-28',
    'User-Agent': 'featherline-triage-example',
    if (session.isOpen) 'Authorization': 'Bearer ${session.key}',
  },
);

/// Who [token] belongs to. This is how a token is checked before it is
/// kept, so it is sent explicitly and not taken from the session.
Future<Account> fetchAccount(String token) => github.get(
  '/user',
  shape: accountShape,
  headers: {'Authorization': 'Bearer $token'},
);

/// A page of the notifications inbox, newest first.
Future<Chunk<Thread>> fetchThreads(String? cursor) => github.page(
  '/notifications',
  cursor,
  shape: threadShape,
  query: const {'all': true, 'per_page': 30},
);

Future<void> markThreadRead(String id) =>
    github.patch<Object?>('/notifications/threads/$id');

/// A page of the user's repositories, most recently pushed first.
Future<Chunk<Repo>> fetchRepos(String? cursor) => github.page(
  '/user/repos',
  cursor,
  shape: repoShape,
  query: const {'sort': 'pushed', 'per_page': 30},
);

/// Whether the signed-in user has starred [repo]. GitHub answers 204 when
/// they have and 404 when they have not.
Future<bool> fetchStarred(RepoRef repo) async {
  try {
    await github.send('GET', '/user/starred/${repo.path}');
    return true;
  } on ServerError catch (error) {
    if (error.status == 404) {
      return false;
    }
    rethrow;
  }
}

/// Stars a repository or takes the star away. Doing either twice leaves
/// GitHub as doing it once does.
Future<void> setStarred(StarChange change) => change.starred
    ? github.put<Object?>('/user/starred/${change.ref.path}')
    : github.delete<Object?>('/user/starred/${change.ref.path}');

/// A page of a repository's issues and pull requests. [state] is `open`,
/// `closed` or `all`.
Future<Chunk<Issue>> fetchIssues(
  RepoRef repo,
  String? cursor, {
  String state = 'open',
}) => github.page(
  '/repos/${repo.path}/issues',
  cursor,
  shape: issueShape,
  query: {'state': state, 'per_page': 30},
);

Future<Issue> fetchIssue(IssueRef issue) => github.get(
  '/repos/${issue.repo.path}/issues/${issue.number}',
  shape: issueShape,
);

Future<Chunk<Comment>> fetchComments(IssueRef issue, String? cursor) =>
    github.page(
      '/repos/${issue.repo.path}/issues/${issue.number}/comments',
      cursor,
      shape: commentShape,
      query: const {'per_page': 30},
    );

Future<void> postComment(NewComment comment) => github.post<Object?>(
  '/repos/${comment.owner}/${comment.repo}/issues/${comment.number}/comments',
  body: {'body': comment.body},
);
