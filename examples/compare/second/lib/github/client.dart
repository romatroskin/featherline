import 'package:featherline/core.dart';

import '../session/session.dart';
import 'models.dart';

final server = api(
  'https://api.github.com',
  headers: () => {
    'Accept': 'application/vnd.github+json',
    if (session.isOpen) 'Authorization': 'Bearer ${session.key}',
  },
  onUnauthorized: signOut,
);

/// One page of the user's repositories; [cursor] is null for the first.
Future<Chunk<Repo>> fetchRepos(String? cursor) => server.page('/user/repos?per_page=30', cursor, shape: repoShape);

/// One repository, by `owner/name`.
Future<Repo> fetchRepo(String path) => server.get('/repos/$path', shape: repoShape);
