/// A stand-in for GitHub, for examples, the check and tests.
library;

import 'package:featherline/core.dart';

import 'logic.dart';

const String sampleToken = 'sample-token';

Map<String, Object?> repoJson(int id, String owner, String name, String? description, int stars) => {
  'id': id,
  'owner': {'login': owner},
  'name': name,
  'description': description,
  'stargazers_count': stars,
};

/// Forty repositories, so the list has a second page.
final List<Map<String, Object?>> sampleRepos = [
  repoJson(1, 'puffpuff', 'featherline', 'A small, declarative layer on top of Flutter.', 1284),
  repoJson(2, 'puffpuff', 'plume', 'A gallery of every screen in every state.', 311),
  repoJson(3, 'ana', 'dotfiles', null, 12),
  for (int i = 4; i <= 40; i++) repoJson(i, 'ana', 'project-$i', 'Project number $i.', i),
];

Object? Function(StubCall call) _signedIn(Object? Function(StubCall call) answer) =>
    (StubCall call) => call.request.headers['authorization'] == 'Bearer $sampleToken'
    ? answer(call)
    : const Reply(401, {'message': 'Bad credentials'});

final Stub sample = stub({
  'GET /user': _signedIn((call) => {'login': 'ana'}),
  'GET /user/repos': _signedIn((call) {
    final int page = int.parse(call.query('page') ?? '1');
    final bool last = page * 30 >= sampleRepos.length;
    return Reply(
      200,
      sampleRepos.skip((page - 1) * 30).take(30).toList(),
      last ? const {} : {'link': '<https://api.github.com/user/repos?per_page=30&page=${page + 1}>; rel="next"'},
    );
  }),
  'GET /repos/:owner/:name': _signedIn((call) {
    final Map<String, Object?>? found = sampleRepos
        .where((r) => (r['owner']! as Map)['login'] == call.path['owner'] && r['name'] == call.path['name'])
        .firstOrNull;
    return found ?? const Reply(404, {'message': 'Not Found'});
  }),
});

List<Override> signedInOnSamples([List<Override> more = const []]) => [
  github.answeredBy(sample.answer),
  token.withValue(sampleToken),
  ...more,
];
