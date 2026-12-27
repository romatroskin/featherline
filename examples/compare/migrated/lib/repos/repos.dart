/// The user's repositories. Logic only.
library;

import 'package:featherline/core.dart';

import '../github/client.dart' as api;
import '../github/models.dart';
import '../session/session.dart';

/// The repositories, a page at a time. What was loaded is kept on the
/// device: it shows at the next start, and stays when loading fails.
final repos = session.paged<Repo, String>(api.fetchRepos, cache: 'repos', shape: repoShape);

/// What the list is narrowed to.
final repoFilter = session.state('');

/// The loaded repositories whose name contains the filter.
final shownRepos = computed<List<Repo>>(() {
  final String text = repoFilter().trim().toLowerCase();
  return [
    for (final Repo repo in repos.data ?? const <Repo>[])
      if (repo.name.toLowerCase().contains(text)) repo,
  ];
});

/// One repository, by `owner/name`, for the screen that shows it.
Resource<Repo> repoAt(String path) => session.resource(() => api.fetchRepo(path));
