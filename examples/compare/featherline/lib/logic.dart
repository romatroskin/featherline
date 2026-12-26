/// The feature's logic. No UI is imported here.
library;

import 'package:featherline/core.dart';

class const Repo(final int id, final String owner, final String name, final String? description, final int stars) {
  String get path => '$owner/$name';
}

final repoShape = shape<Repo>(Repo.new, {
  'id': (r) => r.id,
  'owner.login': (r) => r.owner,
  'name': (r) => r.name,
  'description': (r) => r.description,
  'stargazers_count': (r) => r.stars,
});

final token = secret('token');
final session = scope('session', token.call);

void signOut() => token.clear();

final github = api(
  'https://api.github.com',
  headers: () => {
    'Accept': 'application/vnd.github+json',
    if (session.isOpen) 'Authorization': 'Bearer ${session.key}',
  },
  onUnauthorized: signOut,
);

final tokenField = field('', [(String value) => value.trim().isEmpty ? 'Paste your token' : null]);

final FormGroup signInForm = form(
  [tokenField],
  submit: () async {
    final String candidate = tokenField().trim();
    await github.get<Object?>('/user', headers: {'Authorization': 'Bearer $candidate'});
    token.set(candidate);
    tokenField.reset();
  },
);

String? signInProblem() => switch (signInForm.submitError) {
  null => null,
  Unauthorized() => 'The token was not accepted',
  Offline() => 'No connection',
  final Object other => '$other',
};

final repos = session.paged<Repo, String>(
  (String? cursor) => github.page('/user/repos', cursor, shape: repoShape, query: const {'per_page': 30}),
  cache: 'repos',
  shape: repoShape,
);

final filter = session.state('');

bool matchesFilter(Repo repo) => repo.name.toLowerCase().contains(filter().trim().toLowerCase());

Resource<Repo> repoAt(String path) => session.resource(() => github.get('/repos/$path', shape: repoShape));
