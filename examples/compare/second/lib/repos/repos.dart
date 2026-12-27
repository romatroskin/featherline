import 'package:featherline/core.dart';

import '../github/client.dart';
import '../github/models.dart';
import '../session/session.dart';

/// The user's repositories: fetched while signed in, kept on the device.
final repos = session.paged<Repo, String>(fetchRepos, cache: 'repos', shape: repoShape);

final filter = session.state('');

bool matchesFilter(Repo repo) => repo.name.toLowerCase().contains(filter().trim().toLowerCase());

/// The loaded repositories whose name contains the filter.
final shownRepos = computed(() => (repos().data ?? const <Repo>[]).where(matchesFilter).toList());

/// One repository, by `owner/name`.
Resource<Repo> repoAt(String path) => session.resource(() => fetchRepo(path));
