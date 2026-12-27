/// A stand-in for GitHub that answers from memory, in GitHub's own JSON.
/// Examples and tests put it in place of the network.
library;

import 'package:featherline/core.dart';

const String sampleToken = 'sample-token';

Map<String, Object?> repoJson(int id, String owner, String name, String? description, int stars) => {
  'id': id,
  'owner': {'login': owner},
  'name': name,
  'description': description,
  'stargazers_count': stars,
};

/// Forty repositories, so the list has a second page.
final List<Map<String, Object?>> sampleReposJson = [
  repoJson(1, 'puffpuff', 'featherline', 'A small, declarative layer on top of Flutter.', 1284),
  repoJson(2, 'puffpuff', 'plume', 'A gallery of every screen in every state.', 311),
  repoJson(3, 'ana', 'dotfiles', null, 12),
  for (int i = 4; i <= 40; i++) repoJson(i, 'ana', 'project-$i', 'Project number $i.', i),
];

/// A path that cannot be reached while the rest can. For tests.
String? unreachablePath;

/// True answers every call with 401. For tests.
bool rejectsEveryone = false;

const Reply _notFound = Reply(404, {'message': 'Not Found'});

/// Lets a call through only with the sample token, as GitHub would.
Object? Function(StubCall call) _signedIn(Object? Function(StubCall call) answer) =>
    (StubCall call) => !rejectsEveryone && call.request.headers['authorization'] == 'Bearer $sampleToken'
    ? answer(call)
    : const Reply(401, {'message': 'Bad credentials'});

final Stub sample = stub({
  'GET /user': _signedIn((call) => {'login': 'ana'}),
  // Thirty to a page; the Link header names the next one, as GitHub does.
  'GET /user/repos': _signedIn((call) {
    final int page = int.parse(call.query('page') ?? '1');
    final bool last = page * 30 >= sampleReposJson.length;
    return Reply(200, sampleReposJson.skip((page - 1) * 30).take(30).toList(), {
      if (!last) 'link': '<https://api.github.com/user/repos?per_page=30&page=${page + 1}>; rel="next"',
    });
  }),
  'GET /repos/:owner/:name': _signedIn(
    (call) =>
        sampleReposJson
            .where((r) => (r['owner']! as Map)['login'] == call.path['owner'] && r['name'] == call.path['name'])
            .firstOrNull ??
        _notFound,
  ),
});

/// Answers in place of the network: `github.answeredBy(answer)`.
Future<Reply> answer(Request request) async {
  if (request.url.path == unreachablePath) {
    throw const Offline();
  }
  return sample.answer(request);
}

/// Forgets the calls made and what tests switched off.
void resetSampleServer() {
  unreachablePath = null;
  rejectsEveryone = false;
  sample.reset();
}
