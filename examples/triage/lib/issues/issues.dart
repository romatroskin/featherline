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
  void dispose() {
    for (final Paged<Issue, String> list in _lists.values) {
      list.dispose();
    }
  }

  final RepoRef repo;

  final Cell<IssueFilter> filter = Cell<IssueFilter>(IssueFilter.open);

  /// One list for each filter, each kept on the device under its own name, so
  /// that what was saved for one is never shown for another. A list loads
  /// when it is first shown.
  late final Map<IssueFilter, Paged<Issue, String>> _lists = <IssueFilter, Paged<Issue, String>>{
    for (final IssueFilter each in IssueFilter.values)
      each: session.paged<Issue, String>(
        (String? cursor) => api.fetchIssues(repo, cursor, state: each.name),
        cache: 'issues.${repo.path}.${each.name}',
        shape: issueShape,
      ),
  };

  /// The list for the chosen filter.
  Paged<Issue, String> get list => _lists[filter()]!;

  /// What the titles are searched for. Kept while the screen is open.
  final Cell<String> search = Cell<String>('');

  String get _wanted => search().trim().toLowerCase();

  /// Whether the title of [issue] contains the searched text, whatever the
  /// capitals.
  bool matches(Issue issue) => issue.title.toLowerCase().contains(_wanted);

  /// Whether there are issues, but the search leaves none of them.
  bool get nothingFound {
    final List<Issue> loaded = list.data ?? const <Issue>[];
    return loaded.isNotEmpty && !loaded.any(matches);
  }

  /// Whether nothing was found yet and GitHub has issues not loaded so far.
  /// A list without rows does not load its next page by itself.
  bool get canSearchOlder => nothingFound && list.hasMore;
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
    () => api.fetchIssue(ref),
    cache: 'issue.${ref.repo.path}.${ref.number}',
    shape: issueShape,
  );

  late final Paged<Comment, String> comments = session.paged<Comment, String>(
    (String? cursor) => api.fetchComments(ref, cursor),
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
    // Bring what the user just wrote into view.
    comments.showEnd();
    postComment(NewComment(ref.repo.owner, ref.repo.name, ref.number, body));
    draft.reset();
  }
}

/// Comments on their way to GitHub. Declared once for the app, so one left
/// waiting by an earlier run is sent whichever screen is open.
final postComment = session.queued<NewComment>(
  'postComment',
  api.postComment,
  shape: newCommentShape,
);

/// How many comments are still waiting for a connection.
int waitingComments() => postComment.pending.length;
