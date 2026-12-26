/// The user's repositories. Logic only.
library;

import 'package:featherline/core.dart';

import '../github/client.dart' as api;
import '../github/models.dart';
import '../session/session.dart';

/// Repositories, most recently pushed first, a page at a time.
final repos = session.paged<Repo, String>(
  api.fetchRepos,
  cache: 'repos',
  shape: repoShape,
);

/// What the list is narrowed to.
final repoFilter = session.state('');

/// The loaded repositories whose name or description contains the filter.
final shownRepos = computed<List<Repo>>(() {
  final String text = repoFilter().trim().toLowerCase();
  final List<Repo> all = repos.data ?? const <Repo>[];
  if (text.isEmpty) {
    return all;
  }
  return <Repo>[
    for (final Repo r in all)
      if (r.name.toLowerCase().contains(text) || (r.description ?? '').toLowerCase().contains(text)) r,
  ];
});

/// Stars given and taken away, on their way to GitHub. Declared once for
/// the app, so one left waiting by an earlier run is sent whichever screen
/// is open. They go out in the order they were made, so the last one wins.
final _setStar = session.queued<StarChange>('setStar', api.setStarred, shape: starChangeShape);

/// Whether the user has starred one repository, for the screen that shows
/// it.
class RepoStar implements Disposable {
  RepoStar(this.repo) {
    // GitHub may refuse a change, for example when the token may not star.
    // What was shown ahead of its answer is then wrong, so ask again.
    _whenRefused = effect(() {
      final int refused = _refused();
      final int? before = _refusedBefore;
      _refusedBefore = refused;
      if (before != null && refused > before) {
        untracked(() {
          starred.reload();
          repos.reload();
        });
      }
    });
  }

  @override
  void dispose() {
    _whenRefused.dispose();
    starred.dispose();
  }

  final RepoRef repo;

  /// Kept on the device, so the screen shows it without a connection.
  late final Resource<bool> starred = session.resource(() => api.fetchStarred(repo), cache: 'starred.${repo.path}');

  late final Effect _whenRefused;
  int? _refusedBefore;

  /// How many changes to this repository's star GitHub has refused.
  int _refused() => outbox.failed
      .where((FailedWrite write) => write.name == _setStar.name && starChangeShape.fromJson(write.value).ref == repo)
      .length;

  /// Stars the repository, or takes the star away: at once here, on GitHub
  /// when possible. Does nothing until it is known whether it is starred.
  void toggle() {
    final bool? now = starred.peek().data;
    if (now == null) {
      return;
    }
    final bool next = !now;
    starred.set(next);
    // The list counts the star too.
    repos.mutate((List<Repo> all) => <Repo>[for (final Repo r in all) r.ref == repo ? r.withStars(next ? 1 : -1) : r]);
    _setStar(StarChange(repo.owner, repo.name, next));
  }
}
