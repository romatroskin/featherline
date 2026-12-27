/// The calls the app makes to GitHub. Logic only.
library;

import 'package:featherline/core.dart';

import '../session/session.dart';
import 'models.dart';

/// GitHub, with the signed-in user's token on every request. An answer of
/// 401 signs the user out.
final github = api(
  'https://api.github.com',
  headers: () => {
    'Accept': 'application/vnd.github+json',
    if (session.isOpen) 'Authorization': 'Bearer ${session.key}',
  },
  timeout: const Duration(seconds: 20),
  onUnauthorized: signOut,
);

/// Asks GitHub whether it accepts [token], before the token is kept. It is
/// sent explicitly, because nobody is signed in yet.
Future<void> checkToken(String token) =>
    github.get<Object?>('/user', headers: {'Authorization': 'Bearer $token'});

/// A page of the user's repositories. The next page is the address GitHub
/// names in its Link header.
Future<Chunk<Repo>> fetchRepos(String? cursor) =>
    github.page('/user/repos', cursor, shape: repoShape, query: const {'per_page': 30});

/// One repository, by `owner/name`.
Future<Repo> fetchRepo(String path) => github.get('/repos/$path', shape: repoShape);
