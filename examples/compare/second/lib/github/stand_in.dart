import 'package:featherline/core.dart';

import 'models.dart';

const String sampleToken = 'sample-token';

/// Forty repositories, so the list has a second page.
final List<Repo> sampleRepos = [
  const Repo(1, 'puffpuff', 'featherline', 'A small, declarative layer on top of Flutter.', 1284),
  const Repo(2, 'puffpuff', 'plume', 'A gallery of every screen in every state.', 311),
  const Repo(3, 'ana', 'dotfiles', null, 12),
  for (int i = 4; i <= 40; i++) Repo(i, 'ana', 'project-$i', 'Project number $i.', i),
];

Map<String, Object?> _json(Repo repo) => {
  'id': repo.id,
  'owner': {'login': repo.owner},
  'name': repo.name,
  'description': repo.description,
  'stargazers_count': repo.stars,
};

const _notFound = Reply(404, {'message': 'Not Found'});

/// A stand-in for GitHub, in place of the network.
final sample = stub({
  'GET /user': (call) => const Reply(200, {'login': 'ana'}),
  'GET /user/repos': (call) {
    final page = int.parse(call.query('page') ?? '1');
    final last = page * 30 >= sampleRepos.length;
    return Reply(200, sampleRepos.skip((page - 1) * 30).take(30).map(_json).toList(), {
      if (!last) 'link': '<https://api.github.com/user/repos?per_page=30&page=${page + 1}>; rel="next"',
    });
  },
  'GET /repos/:owner/:name': (call) {
    final found = sampleRepos.where((r) => r.owner == call.path['owner'] && r.name == call.path['name']).firstOrNull;
    return found == null ? _notFound : Reply(200, _json(found));
  },
});

/// The stand-in, accepting only [sampleToken].
Future<Reply> sampleAnswer(Request request) async =>
    request.headers['authorization'] == 'Bearer $sampleToken'
    ? await sample.answer(request)
    : const Reply(401, {'message': 'Bad credentials'});
