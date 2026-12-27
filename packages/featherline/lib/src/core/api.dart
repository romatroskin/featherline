/// Talking to a server. Pure Dart: no Flutter imports.
library;

import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'outbox.dart';
import 'paged.dart';
import 'reactive.dart';
import 'resource.dart';
import 'route_pattern.dart';
import 'shape.dart';

/// One call to a server.
class Request {
  /// A request with its [method], [url], [headers] and [body].
  const Request(this.method, this.url, {this.headers = const <String, String>{}, this.body});

  /// `GET`, `POST` and so on.
  final String method;

  /// The full address, with the query in it.
  final Uri url;

  /// The headers, with names in lower case.
  final Map<String, String> headers;

  /// What is sent, before it is written as JSON. Null for no body.
  final Object? body;

  /// The value of a query parameter, or null.
  String? operator [](String parameter) => url.queryParameters[parameter];

  @override
  String toString() => '$method ${url.path}';
}

/// What a server answered.
class Reply {
  /// An answer with a [status], and optionally a [body] and [headers].
  const Reply(this.status, [this.body, this.headers = const <String, String>{}]);

  /// The HTTP status, such as 200 or 404.
  final int status;

  /// The answer, read as JSON when it is JSON, otherwise as text. Null when
  /// there was none.
  final Object? body;

  /// The answer's headers, with names in lower case.
  final Map<String, String> headers;

  static final RegExp _nextLink = RegExp(r'<([^>]+)>;\s*rel="next"');

  /// The address of the next page, when the server names one in a `Link`
  /// header, as GitHub and many others do.
  String? get next => _nextLink.firstMatch(headers['link'] ?? '')?.group(1);
}

/// Sends a request and gives the answer. The network is one; a [Stub] is
/// another.
typedef Transport = Future<Reply> Function(Request request);

/// There is no connection, or the server did not answer in time. Whatever
/// was being fetched can be tried again later.
class Offline implements Exception {
  /// There is no connection; [cause] is what the network layer reported.
  const Offline([this.cause]);

  /// What the network layer reported, if anything.
  final Object? cause;

  @override
  String toString() => 'No connection';
}

/// The server does not know who is asking: the token is missing, wrong or
/// expired.
class Unauthorized implements Exception {
  /// The server answered 401, with [message] to show.
  const Unauthorized([this.message = 'Not signed in']);

  /// A sentence a user can read.
  final String message;

  @override
  String toString() => message;
}

/// The server answered with an error that is none of the above.
class ServerError implements Exception {
  /// The server answered [status], with [message] to show and the answer's [body].
  const ServerError(this.status, this.message, [this.body]);

  /// The HTTP status, such as 404 or 500.
  final int status;

  /// The server's own message when it sent one, otherwise a general sentence.
  final String message;

  /// The body of the answer, decoded when it was JSON.
  final Object? body;

  @override
  String toString() => message;
}

final http.Client _client = http.Client();

/// Sends [request] over the network.
Future<Reply> overNetwork(Request request, {Duration timeout = const Duration(seconds: 30)}) async {
  final call = http.Request(request.method, request.url)..headers.addAll(request.headers);
  final Object? body = request.body;
  if (body != null) {
    call.headers.putIfAbsent('content-type', () => 'application/json; charset=utf-8');
    call.body = body is String ? body : jsonEncode(body);
  }
  final http.Response response;
  try {
    response = await http.Response.fromStream(await _client.send(call)).timeout(timeout);
  } on http.ClientException catch (error) {
    throw Offline(error);
  } on TimeoutException catch (error) {
    throw Offline(error);
  }
  final String text = utf8.decode(response.bodyBytes, allowMalformed: true);
  Object? decoded = text.isEmpty ? null : text;
  if (text.isNotEmpty && (response.headers['content-type'] ?? '').contains('json')) {
    try {
      decoded = jsonDecode(text);
    } on FormatException {
      // Said to be JSON but is not; keep the text.
    }
  }
  return Reply(response.statusCode, decoded, response.headers);
}

/// A server the app talks to. Create one with [api].
class Api {
  Api._(this.base, this._headers, this.timeout, this._onUnauthorized, Transport? transport) : _transport = transport;

  /// The address every path is added to.
  final String base;

  /// How long to wait for an answer.
  final Duration timeout;

  final Map<String, String> Function()? _headers;
  final void Function()? _onUnauthorized;
  Transport? _transport;

  /// Sends requests through [transport] from now on, instead of over the
  /// network. For tests; examples use [answeredBy].
  void use(Transport? transport) => _transport = transport;

  /// Has [transport], usually a [Stub], answer in place of the network
  /// while an example or test is active.
  Override answeredBy(Transport transport) {
    Transport? saved;
    return Override(
      apply: () {
        saved = _transport;
        _transport = transport;
      },
      restore: () => _transport = saved,
    );
  }

  Uri _url(String pathOrUrl, Map<String, Object?>? query) {
    final Uri url = Uri.parse(pathOrUrl.contains('://') ? pathOrUrl : '$base$pathOrUrl');
    if (query == null || query.isEmpty) {
      return url;
    }
    return url.replace(
      queryParameters: <String, String>{
        ...url.queryParameters,
        for (final MapEntry<String, Object?> entry in query.entries)
          if (entry.value != null) entry.key: '${entry.value}',
      },
    );
  }

  static String _message(Reply reply) {
    final Object? body = reply.body;
    if (body is Map) {
      for (final String key in const <String>['message', 'error', 'detail', 'title']) {
        if (body[key] is String) {
          return body[key] as String;
        }
      }
    }
    return body is String && body.length < 200 ? body : 'The server answered ${reply.status}';
  }

  /// Sends a request and gives the answer as it came. The typed calls below
  /// are built on it; use it when you need the status or the headers.
  ///
  /// Throws [Offline] when there is no connection, [Unauthorized] on 401,
  /// [Rejected] when the server refuses a write for good (400, 403, 404,
  /// 409, 410, 422), which a queued write sets aside instead of retrying,
  /// and [ServerError] for any other error.
  ///
  /// [headers] are added to this one request, over the api's own.
  Future<Reply> send(
    String method,
    String path, {
    Map<String, Object?>? query,
    Object? body,
    Map<String, String>? headers,
  }) async {
    final request = Request(
      method,
      _url(path, query),
      // Read without subscribing: the headers usually hold the token. Names
      // are put in lower case, as header names do not depend on case.
      headers: <String, String>{
        'accept': 'application/json',
        for (final MapEntry<String, String> header
            in (untracked(() => _headers?.call()) ?? const <String, String>{}).entries)
          header.key.toLowerCase(): header.value,
        for (final MapEntry<String, String> header in (headers ?? const <String, String>{}).entries)
          header.key.toLowerCase(): header.value,
      },
      body: body,
    );
    final Transport? transport = _transport;
    final Reply reply;
    try {
      reply = transport == null ? await overNetwork(request, timeout: timeout) : await transport(request);
    } on TimeoutException catch (error) {
      throw Offline(error);
    }
    if (reply.status < 300) {
      return reply;
    }
    final String message = _message(reply);
    if (reply.status == 401) {
      _onUnauthorized?.call();
      throw Unauthorized(message);
    }
    const List<int> refused = <int>[400, 403, 404, 409, 410, 422];
    if (method != 'GET' && refused.contains(reply.status)) {
      throw Rejected(message);
    }
    throw ServerError(reply.status, message, reply.body);
  }

  T _read<T>(Reply reply, Shape<T>? shape) => shape == null ? reply.body as T : shape.fromJson(reply.body);

  /// Fetches [path] and reads the answer with [shape], or as plain JSON
  /// without one.
  Future<T> get<T>(String path, {Map<String, Object?>? query, Shape<T>? shape, Map<String, String>? headers}) async =>
      _read(await send('GET', path, query: query, headers: headers), shape);

  /// Fetches one page of a list, for [paged].
  ///
  /// ```dart
  /// final repos = paged((cursor) => github.page('/user/repos', cursor, shape: repoShape));
  /// ```
  ///
  /// [cursor] is what the previous page gave as its `next`, or null for the
  /// first page. By default the next page is the address in the server's
  /// `Link` header and is fetched as it is. For a server that says it some
  /// other way, [next] reads it from the answer and [cursorParameter] names
  /// the query parameter to send it back in. [items] finds the list when
  /// the answer wraps it, as in `{"data": [...]}`.
  Future<Chunk<T>> page<T>(
    String path,
    Object? cursor, {
    required Shape<T> shape,
    Map<String, Object?>? query,
    Object? Function(Reply reply)? next,
    String? cursorParameter,
    Object? Function(Object? body)? items,
  }) async {
    final Reply reply;
    if (cursor == null) {
      reply = await send('GET', path, query: query);
    } else if (cursorParameter != null) {
      reply = await send('GET', path, query: <String, Object?>{...?query, cursorParameter: cursor});
    } else {
      // The server named the whole address of this page.
      reply = await send('GET', '$cursor');
    }
    return Chunk<T>(
      shape.list.fromJson(items == null ? reply.body : items(reply.body)),
      next: next == null ? reply.next : next(reply),
    );
  }

  /// Sends [body] with POST. Gives the answer read with [shape], or as
  /// plain JSON without one.
  Future<T> post<T>(String path, {Object? body, Map<String, Object?>? query, Shape<T>? shape}) async =>
      _read(await send('POST', path, query: query, body: body), shape);

  /// Sends a PUT to [path] with [body] as JSON, and reads the answer through
  /// [shape] when one is given.
  Future<T> put<T>(String path, {Object? body, Map<String, Object?>? query, Shape<T>? shape}) async =>
      _read(await send('PUT', path, query: query, body: body), shape);

  /// Sends a PATCH to [path] with [body] as JSON, and reads the answer through
  /// [shape] when one is given.
  Future<T> patch<T>(String path, {Object? body, Map<String, Object?>? query, Shape<T>? shape}) async =>
      _read(await send('PATCH', path, query: query, body: body), shape);

  /// Sends a DELETE to [path], and reads the answer through [shape] when one is
  /// given.
  Future<T> delete<T>(String path, {Object? body, Map<String, Object?>? query, Shape<T>? shape}) async =>
      _read(await send('DELETE', path, query: query, body: body), shape);
}

/// Declares a server the app talks to.
///
/// ```dart
/// final github = api(
///   'https://api.github.com',
///   headers: () => {'Authorization': 'Bearer ${session.key}'},
///   onUnauthorized: signOut,
/// );
///
/// Future<Account> me() => github.get('/user', shape: accountShape);
/// await github.post('/repos/$repo/issues/$n/comments', body: {'body': text});
/// ```
///
/// Answers are read as JSON and, with a [Shape], into your types. [headers]
/// is called for every request, so it can read the current token.
/// [onUnauthorized] runs when the server answers 401, which is the moment
/// to sign the user out.
Api api(
  String base, {
  Map<String, String> Function()? headers,
  Duration timeout = const Duration(seconds: 30),
  void Function()? onUnauthorized,
  Transport? transport,
}) =>
    Api._(base.endsWith('/') ? base.substring(0, base.length - 1) : base, headers, timeout, onUnauthorized, transport);

/// What a stand-in route is given: the request, and the values of the
/// `:name` parts of its path.
class StubCall {
  /// A request the stand-in matched, with the parts of its [path].
  const StubCall(this.request, this.path);

  /// The whole request: its address, headers and body.
  final Request request;

  /// The values of the route's parameters: for `/repos/:owner`, `path['owner']`.
  final Map<String, String> path;

  /// A query parameter, or null.
  String? query(String name) => request.url.queryParameters[name];

  /// What was sent.
  Object? get body => request.body;
}

/// A stand-in for a server: a table of routes answered from memory. Create
/// one with [stub].
class Stub {
  Stub._(Map<String, Object? Function(StubCall call)> routes, this._accepts)
    : _routes = <(String, RoutePattern, Object? Function(StubCall))>[
        for (final MapEntry<String, Object? Function(StubCall)> route in routes.entries)
          (
            route.key.substring(0, route.key.indexOf(' ')).toUpperCase(),
            RoutePattern(route.key.substring(route.key.indexOf(' ') + 1).trim()),
            route.value,
          ),
      ];

  final List<(String, RoutePattern, Object? Function(StubCall))> _routes;
  final bool Function(Request request)? _accepts;
  final List<(String, RoutePattern, Reply?)> _failing = <(String, RoutePattern, Reply?)>[];

  /// Makes one route fail until [reset]: with [reply] when given, as in
  /// `sample.fail('GET /todos', const Reply(500))`, and otherwise as
  /// [Offline], as if the connection dropped for that request alone.
  void fail(String route, [Reply? reply]) {
    final int space = route.indexOf(' ');
    _failing.add((route.substring(0, space).toUpperCase(), RoutePattern(route.substring(space + 1).trim()), reply));
  }

  /// Every request answered or refused, in order, as `GET /path`.
  final List<String> calls = <String>[];

  /// Whether the stand-in answers at all. Set to false, every request fails
  /// as [Offline], to try an app without a connection.
  bool reachable = true;

  /// Answers [request] from the routes. Pass this wherever a [Transport] is
  /// wanted: `github.answeredBy(sample.answer)`.
  Future<Reply> answer(Request request) async {
    if (!reachable) {
      throw const Offline();
    }
    calls.add('$request');
    if (!(_accepts?.call(request) ?? true)) {
      return const Reply(401, <String, Object?>{'message': 'Bad credentials'});
    }
    for (final (String method, RoutePattern pattern, Reply? reply) in _failing) {
      if (method == request.method && pattern.match(request.url.path) != null) {
        if (reply == null) {
          throw const Offline();
        }
        return reply;
      }
    }
    for (final (String method, RoutePattern pattern, Object? Function(StubCall) handler) in _routes) {
      if (method != request.method) {
        continue;
      }
      final Map<String, String>? values = pattern.match(request.url.path);
      if (values == null) {
        continue;
      }
      final Object? answer = handler(StubCall(request, values));
      return answer is Reply ? answer : Reply(200, answer);
    }
    return Reply(404, <String, Object?>{'message': 'No stand-in route for $request'});
  }

  /// Forgets the calls made so far and answers again, every route included.
  void reset() {
    calls.clear();
    _failing.clear();
    reachable = true;
  }
}

/// Declares a stand-in for a server, so examples, the gallery and tests run
/// without a network and always show the same thing.
///
/// ```dart
/// final sample = stub({
///   'GET /user': (call) => {'login': 'ana', 'name': 'Ana Torres'},
///   'GET /repos/:owner/:repo/issues': (call) => issuesOf(call.path['repo']!, state: call.query('state')),
///   'POST /repos/:owner/:repo/issues/:number/comments': (call) => Reply(201, call.body),
/// });
///
/// example('loaded', [github.answeredBy(sample.answer)])
/// ```
///
/// A route is a method and a path; `:name` parts match anything and arrive
/// in `call.path`. A handler gives the body of a 200 answer, or a [Reply]
/// for another status or for headers. A request no route matches gets 404.
///
/// With [accepts], a request it turns down is answered 401 whatever its
/// route, which is how a server treats a wrong token:
///
/// ```dart
/// stub({...}, accepts: (request) => request.headers['authorization'] == 'Bearer sample-token')
/// ```
///
/// Header names arrive in lower case.
Stub stub(Map<String, Object? Function(StubCall call)> routes, {bool Function(Request request)? accepts}) =>
    Stub._(routes, accepts);
