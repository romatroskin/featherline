/// Talks to GitHub's REST API. Pure Dart: no UI is imported here.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:featherline/core.dart';

import 'models.dart';

/// One call to the API.
class const Request(final String method, final Uri url, final String token, [final Object? body]);

/// What came back: the status, the decoded JSON, and the address of the next
/// page when there is one.
class const Reply(final int status, final Object? body, [final String? next]);

/// Sends a request. The app uses [overHttp]; tests put a stand-in here.
Future<Reply> Function(Request request) transport = overHttp;

const String _api = 'https://api.github.com';
final RegExp _nextLink = RegExp(r'<([^>]+)>;\s*rel="next"');

final HttpClient _http = HttpClient()
  ..findProxy = HttpClient.findProxyFromEnvironment
  ..connectionTimeout = const Duration(seconds: 15);

/// Sends [request] to GitHub.
Future<Reply> overHttp(Request request) async {
  final HttpClientRequest call = await _http.openUrl(request.method, request.url);
  call.headers
    ..set(HttpHeaders.acceptHeader, 'application/vnd.github+json')
    ..set(HttpHeaders.userAgentHeader, 'featherline-triage-example')
    ..set(HttpHeaders.authorizationHeader, 'Bearer ${request.token}')
    ..set('X-GitHub-Api-Version', '2022-11-28');
  final Object? body = request.body;
  if (body != null) {
    call.headers.contentType = ContentType.json;
    call.write(jsonEncode(body));
  }
  final HttpClientResponse response = await call.close().timeout(const Duration(seconds: 30));
  final String text = await utf8.decodeStream(response);
  return Reply(
    response.statusCode,
    text.isEmpty ? null : jsonDecode(text),
    _nextLink.firstMatch(response.headers.value('link') ?? '')?.group(1),
  );
}

/// There is no connection, or GitHub did not answer in time.
class NoConnection implements Exception {
  const NoConnection();

  @override
  String toString() => 'No connection';
}

/// GitHub does not accept the token.
class BadToken implements Exception {
  const BadToken();

  @override
  String toString() => 'The token was not accepted';
}

/// GitHub answered with an error.
class ApiError implements Exception {
  const ApiError(this.status, this.message);

  final int status;
  final String message;

  @override
  String toString() => message;
}

Future<Reply> _call(String method, String pathOrUrl, String token, {Map<String, String>? query, Object? body}) async {
  final Uri base = Uri.parse(pathOrUrl.startsWith('http') ? pathOrUrl : '$_api$pathOrUrl');
  final Uri url = query == null ? base : base.replace(queryParameters: <String, String>{...base.queryParameters, ...query});
  final Reply reply;
  try {
    reply = await transport(Request(method, url, token, body));
  } on SocketException {
    throw const NoConnection();
  } on HandshakeException {
    throw const NoConnection();
  } on HttpException {
    throw const NoConnection();
  } on TimeoutException {
    throw const NoConnection();
  }
  if (reply.status < 300) {
    return reply;
  }
  final Object? answer = reply.body;
  final String message = answer is Map && answer['message'] is String
      ? answer['message'] as String
      : 'GitHub answered ${reply.status}';
  if (reply.status == 401) {
    throw const BadToken();
  }
  // GitHub understood the request and refused it. Sending the same thing
  // again cannot help, so a queued write sets it aside instead of retrying.
  if (method != 'GET' && (reply.status == 403 || reply.status == 404 || reply.status == 410 || reply.status == 422)) {
    throw Rejected(message);
  }
  throw ApiError(reply.status, message);
}

Chunk<T> _page<T>(Reply reply, Shape<T> item) => Chunk<T>(item.list.fromJson(reply.body), next: reply.next);

/// Who the token belongs to. Also how a token is checked.
Future<Account> fetchAccount(String token) async =>
    accountShape.fromJson((await _call('GET', '/user', token)).body);

/// A page of the notifications inbox, newest first. [cursor] is the address
/// GitHub gave for the next page.
Future<Chunk<Thread>> fetchThreads(String token, String? cursor) async => _page(
  await _call('GET', cursor ?? '/notifications', token, query: cursor == null ? const {'all': 'true', 'per_page': '30'} : null),
  threadShape,
);

Future<void> markThreadRead(String token, String id) => _call('PATCH', '/notifications/threads/$id', token);

/// A page of the user's repositories, most recently pushed first.
Future<Chunk<Repo>> fetchRepos(String token, String? cursor) async => _page(
  await _call('GET', cursor ?? '/user/repos', token, query: cursor == null ? const {'sort': 'pushed', 'per_page': '30'} : null),
  repoShape,
);

Future<Repo> fetchRepo(String token, RepoRef repo) async =>
    repoShape.fromJson((await _call('GET', '/repos/${repo.path}', token)).body);

/// A page of a repository's issues and pull requests. [state] is `open`,
/// `closed` or `all`.
Future<Chunk<Issue>> fetchIssues(String token, RepoRef repo, String? cursor, {String state = 'open'}) async => _page(
  await _call(
    'GET',
    cursor ?? '/repos/${repo.path}/issues',
    token,
    query: cursor == null ? <String, String>{'state': state, 'per_page': '30'} : null,
  ),
  issueShape,
);

Future<Issue> fetchIssue(String token, IssueRef issue) async =>
    issueShape.fromJson((await _call('GET', '/repos/${issue.repo.path}/issues/${issue.number}', token)).body);

Future<Chunk<Comment>> fetchComments(String token, IssueRef issue, String? cursor) async => _page(
  await _call(
    'GET',
    cursor ?? '/repos/${issue.repo.path}/issues/${issue.number}/comments',
    token,
    query: cursor == null ? const {'per_page': '30'} : null,
  ),
  commentShape,
);

Future<void> postComment(String token, NewComment comment) => _call(
  'POST',
  '/repos/${comment.owner}/${comment.repo}/issues/${comment.number}/comments',
  token,
  body: <String, Object?>{'body': comment.body},
);
