/// Issues and pull requests, their comments, and writing a comment. Logic
/// only.
///
/// What belongs to one screen is made by that screen, with `keep`, from the
/// classes here: it exists while the screen is open and is let go after.
library;

import 'package:featherline/core.dart';

import '../github/client.dart' as api;
import '../github/models.dart';
import '../session/session.dart';

/// Which issues a repository screen lists.
enum IssueFilter { open, closed, all }

/// The issues of one repository, for the screen that shows them.
class RepoIssues implements Disposable {
  RepoIssues(this.repo);

  @override
  void dispose() => list.dispose();

  final RepoRef repo;

  final Cell<IssueFilter> filter = Cell<IssueFilter>(IssueFilter.open);

  /// The list. It reads the filter before waiting for anything, so it starts
  /// over when the filter changes.
  late final Paged<Issue, String> list = session.paged<Issue, String>(
    (String? cursor) => api.fetchIssues(session.key, repo, cursor, state: filter().name),
    cache: 'issues.${repo.path}',
    shape: issueShape,
  );
}

/// One issue with its comments, for the screen that shows it.
class IssueThread implements Disposable {
  IssueThread(this.ref);

  @override
  void dispose() {
    issue.dispose();
    comments.dispose();
  }

  final IssueRef ref;

  late final Resource<Issue> issue = session.resource(
    () => api.fetchIssue(session.key, ref),
    cache: 'issue.${ref.repo.path}.${ref.number}',
    shape: issueShape,
  );

  late final Paged<Comment, String> comments = session.paged<Comment, String>(
    (String? cursor) => api.fetchComments(session.key, ref, cursor),
    cache: 'comments.${ref.repo.path}.${ref.number}',
    shape: commentShape,
  );

  /// The comment being written.
  final Field<String> draft = field('', [maxLength(65536)]);

  /// Posts the draft: shown at once, marked as waiting, and sent to GitHub
  /// now or when there is a connection again.
  void send(Account author) {
    final String body = draft().trim();
    if (body.isEmpty) {
      return;
    }
    comments.mutate(
      (List<Comment> all) => <Comment>[
        ...all,
        Comment(-DateTime.now().microsecondsSinceEpoch, author.login, author.avatarUrl, body, DateTime.now(), true),
      ],
    );
    postComment(NewComment(ref.repo.owner, ref.repo.name, ref.number, body));
    draft.reset();
  }
}

/// Comments on their way to GitHub. Declared once for the app, so one left
/// waiting by an earlier run is sent whichever screen is open.
final postComment = session.queued<NewComment>(
  'postComment',
  (NewComment comment) => api.postComment(session.key, comment),
  shape: newCommentShape,
);

/// How many comments are still waiting for a connection.
int waitingComments() => postComment.pending.length;
