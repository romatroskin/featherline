/// What the app knows about GitHub, and how each thing is written as JSON.
///
/// Each shape follows GitHub's own format, so one description serves both
/// for reading the API and for keeping data on the device.
library;

import 'package:featherline/core.dart';

/// The signed-in user.
class const Account(
  final String login,
  final String? name,
  final String avatarUrl,
  final int publicRepos,
  final int followers,
);

final accountShape = shape<Account>(Account.new, {
  'login': (a) => a.login,
  'name': (a) => a.name,
  'avatar_url': (a) => a.avatarUrl,
  'public_repos': (a) => a.publicRepos,
  'followers': (a) => a.followers,
});

/// Names a repository: `owner/name`.
class const RepoRef(final String owner, final String name) {
  String get path => '$owner/$name';

  static RepoRef parse(String fullName) {
    final List<String> parts = fullName.split('/');
    return RepoRef(parts.first, parts.length > 1 ? parts[1] : '');
  }

  @override
  bool operator ==(Object other) =>
      other is RepoRef && other.owner == owner && other.name == name;

  @override
  int get hashCode => Object.hash(owner, name);

  @override
  String toString() => path;
}

class const Repo(
  final int id,
  final String owner,
  final String name,
  final String? description,
  final int stars,
  final String? language,
  final int openIssues,
  final bool private,
  final DateTime? pushedAt,
) {
  RepoRef get ref => RepoRef(owner, name);

  /// The same repository with [stars] changed by [by].
  Repo withStars(int by) => Repo(
    id,
    owner,
    name,
    description,
    stars + by < 0 ? 0 : stars + by,
    language,
    openIssues,
    private,
    pushedAt,
  );
}

final repoShape = shape<Repo>(
  Repo.new,
  {
    'id': (r) => r.id,
    'owner.login': (r) => r.owner,
    'name': (r) => r.name,
    'description': (r) => r.description,
    'stargazers_count': (r) => r.stars,
    'language': (r) => r.language,
    'open_issues_count': (r) => r.openIssues,
    'private': (r) => r.private,
    'pushed_at': (r) => r.pushedAt,
  },
  using: {'pushed_at': date},
);

/// A star given to a repository on this device, or taken away, on its way
/// to GitHub.
class const StarChange(
  final String owner,
  final String repo,
  final bool starred,
) {
  RepoRef get ref => RepoRef(owner, repo);
}

final starChangeShape = shape<StarChange>(StarChange.new, {
  'owner': (c) => c.owner,
  'repo': (c) => c.repo,
  'starred': (c) => c.starred,
});

/// Names an issue or pull request: a repository and a number.
class const IssueRef(final RepoRef repo, final int number) {
  @override
  bool operator ==(Object other) =>
      other is IssueRef && other.repo == repo && other.number == number;

  @override
  int get hashCode => Object.hash(repo, number);

  @override
  String toString() => '$repo#$number';
}

class const Label(final String name, final String color);

final labelShape = shape<Label>(Label.new, {
  'name': (l) => l.name,
  'color': (l) => l.color,
});

/// An issue or a pull request. GitHub lists both as issues; a pull request
/// is one that carries a `pull_request` field.
class const Issue(
  final int number,
  final String title,
  final String state,
  final String author,
  final String authorAvatar,
  final int comments,
  final List<Label> labels,
  final DateTime createdAt,
  final String? body,
  final bool isPull,
) {
  bool get isOpen => state == 'open';
}

final issueShape = shape<Issue>(
  Issue.new,
  {
    'number': (i) => i.number,
    'title': (i) => i.title,
    'state': (i) => i.state,
    'user.login': (i) => i.author,
    'user.avatar_url': (i) => i.authorAvatar,
    'comments': (i) => i.comments,
    'labels': (i) => i.labels,
    'created_at': (i) => i.createdAt,
    'body': (i) => i.body,
    'pull_request': (i) => i.isPull,
  },
  using: {
    'labels': labelShape.list,
    'created_at': date,
    'pull_request': present,
  },
);

class const Comment(
  final int id,
  final String author,
  final String authorAvatar,
  final String body,
  final DateTime createdAt, [

  /// True while the comment is written here but not yet on GitHub.
  final bool waiting = false,
]);

final commentShape = shape<Comment>(
  Comment.new,
  {
    'id': (c) => c.id,
    'user.login': (c) => c.author,
    'user.avatar_url': (c) => c.authorAvatar,
    'body': (c) => c.body,
    'created_at': (c) => c.createdAt,
    'waiting': (c) => c.waiting,
  },
  using: {'created_at': date},
);

/// One line of the notifications inbox.
class const Thread(
  final String id,
  final String repo,
  final String title,
  final String kind,
  final String? subjectUrl,
  final String reason,
  final bool unread,
  final DateTime updatedAt,
) {
  /// The issue or pull request this is about, when it is about one.
  IssueRef? get issue {
    final String? url = subjectUrl;
    if (url == null || (kind != 'Issue' && kind != 'PullRequest')) {
      return null;
    }
    final int? number = int.tryParse(url.split('/').last);
    return number == null ? null : IssueRef(RepoRef.parse(repo), number);
  }

  Thread read() =>
      Thread(id, repo, title, kind, subjectUrl, reason, false, updatedAt);
}

final threadShape = shape<Thread>(
  Thread.new,
  {
    'id': (t) => t.id,
    'repository.full_name': (t) => t.repo,
    'subject.title': (t) => t.title,
    'subject.type': (t) => t.kind,
    'subject.url': (t) => t.subjectUrl,
    'reason': (t) => t.reason,
    'unread': (t) => t.unread,
    'updated_at': (t) => t.updatedAt,
  },
  using: {'updated_at': date},
);

/// A comment written on this device, on its way to GitHub.
class const NewComment(
  final String owner,
  final String repo,
  final int number,
  final String body,
) {
  IssueRef get issue => IssueRef(RepoRef(owner, repo), number);
}

final newCommentShape = shape<NewComment>(NewComment.new, {
  'owner': (c) => c.owner,
  'repo': (c) => c.repo,
  'number': (c) => c.number,
  'body': (c) => c.body,
});
