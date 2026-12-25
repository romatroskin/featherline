/// The user's repositories. Logic only.
library;

import 'package:featherline/core.dart';

import '../github/client.dart' as api;
import '../github/models.dart';
import '../session/session.dart';

/// Repositories, most recently pushed first, a page at a time.
final repos = session.paged<Repo, String>(
  (String? cursor) => api.fetchRepos(session.key, cursor),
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
