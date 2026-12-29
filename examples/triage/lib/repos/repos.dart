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
      if (r.name.toLowerCase().contains(text) ||
          (r.description ?? '').toLowerCase().contains(text))
        r,
  ];
});

/// Counts the changes of star GitHub has refused, so that a screen showing
/// a star asks again.
final _starsRefused = session.state(0);

/// Stars given and taken away, on their way to GitHub. Declared once for
/// the app, so one left waiting by an earlier run is sent whichever screen
/// is open. They go out in the order they were made, so the last one wins.
///
/// GitHub may refuse one, for example when the token may not star. What
/// was shown ahead of its answer is then wrong, so both the star and the
/// list are asked for again.
final _setStar = session.queued<StarChange>(
  'setStar',
  api.setStarred,
  shape: starChangeShape,
  onRejected: starRefused,
  // Star, unstar, star without a connection: only the last has to be sent.
  about: (StarChange change) => change.ref.path,
);

void starRefused(StarChange change, Object error) {
  _starsRefused.update((int n) => n + 1);
  repos.reload();
}

/// Whether the user has starred one repository, for the screen that shows
/// it.
class RepoStar implements Disposable {
  RepoStar(this.repo);

  @override
  void dispose() => starred.dispose();

  final RepoRef repo;

  /// Kept on the device, so the screen shows it without a connection. It
  /// reads the count of refusals before waiting for anything, so it asks
  /// again when a change is refused.
  late final Resource<bool> starred = session.resource(() {
    _starsRefused();
    return api.fetchStarred(repo);
  }, cache: 'starred.${repo.path}');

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
    repos.mutate(
      (List<Repo> all) => <Repo>[
        for (final Repo r in all)
          r.ref == repo ? r.withStars(next ? 1 : -1) : r,
      ],
    );
    _setStar(StarChange(repo.owner, repo.name, next));
  }
}
