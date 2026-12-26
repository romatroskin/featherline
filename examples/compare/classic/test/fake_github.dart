import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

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

/// A stand-in for GitHub, in place of the network.
class FakeGitHub implements HttpClientAdapter {
  /// False acts as a lost connection.
  bool reachable = true;

  /// A path that cannot be reached while the rest can.
  String? unreachablePath;

  /// True answers every call with 401.
  bool rejectsEveryone = false;

  final List<String> calls = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final path = options.uri.path;
    if (!reachable || path == unreachablePath) {
      throw DioException.connectionError(requestOptions: options, reason: 'no connection');
    }
    calls.add('${options.method} $path');
    if (rejectsEveryone || options.headers['Authorization'] != 'Bearer $sampleToken') {
      return _json(401, {'message': 'Bad credentials'});
    }
    if (path == '/user') {
      return _json(200, {'login': 'ana'});
    }
    if (path == '/user/repos') {
      final page = int.parse(options.uri.queryParameters['page'] ?? '1');
      final last = page * 30 >= sampleRepos.length;
      return _json(200, sampleRepos.skip((page - 1) * 30).take(30).toList(), {
        if (!last) 'link': ['<https://api.github.com/user/repos?per_page=30&page=${page + 1}>; rel="next"'],
      });
    }
    final parts = path.split('/');
    if (parts.length == 4 && parts[1] == 'repos') {
      final found = sampleRepos
          .where((r) => (r['owner']! as Map)['login'] == parts[2] && r['name'] == parts[3])
          .firstOrNull;
      return found == null ? _json(404, {'message': 'Not Found'}) : _json(200, found);
    }
    return _json(404, {'message': 'Not Found'});
  }

  ResponseBody _json(int status, Object? body, [Map<String, List<String>> headers = const {}]) =>
      ResponseBody.fromString(
        jsonEncode(body),
        status,
        headers: {
          'content-type': ['application/json; charset=utf-8'],
          ...headers,
        },
      );

  @override
  void close({bool force = false}) {}
}
