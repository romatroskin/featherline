/// Talking to a server. Pure Dart: no Flutter imports.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart' show MediaType;

import 'files_none.dart' if (dart.library.io) 'files_io.dart';
import 'outbox.dart';
import 'paged.dart';
import 'reactive.dart';
import 'resource.dart';
import 'route_pattern.dart';
import 'shape.dart';
import 'quill.dart';

/// One call to a server.
class Request {
  /// A request with its [method], [url], [headers] and [body].
  const Request(
    this.method,
    this.url, {
    this.headers = const <String, String>{},
    this.body,
    this.upload,
    this.saveTo,
    this.cancel,
    this.onProgress,
    this.resume = true,
  });

  /// Whether a download that stopped goes on from where it stopped. See
  /// [Api.download].
  final bool resume;

  /// A file sent with the request as a form, when there is one. [body] is
  /// then left out.
  final Upload? upload;

  /// The path of the file the answer is saved to as it arrives, when it is
  /// a download. See [Api.download].
  final String? saveTo;

  /// What stops the request early, when the caller gave one.
  final Cancel? cancel;

  /// Told how much of an [upload] has been sent, or of a download has
  /// arrived, from 0 to 1.
  final void Function(double sent)? onProgress;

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

/// Stops a request that is no longer wanted: a search the user typed past,
/// an upload they gave up on.
///
/// ```dart
/// final cancel = Cancel();
/// final found = server.get('/search', query: {'q': text}, cancel: cancel);
/// ...
/// cancel();   // the request stops, and `found` fails with Cancelled
/// ```
///
/// One can be given to several requests, and stops them all.
class Cancel {
  final Completer<void> _done = Completer<void>();

  /// Whether [call] has been made.
  bool get isCancelled => _done.isCompleted;

  /// Stops every request this was given to. Doing it twice is harmless.
  void call() {
    if (!_done.isCompleted) {
      _done.complete();
    }
  }
}

/// A request was stopped by its [Cancel] before the answer arrived.
class Cancelled implements Exception {
  /// A request that was stopped.
  const Cancelled();

  @override
  String toString() => 'Cancelled';
}

/// A file sent to a server as part of a form. See [Api.upload].
class Upload {
  /// A file of [bytes] called [filename], sent as the form field [field]
  /// along with the other [fields].
  const Upload(
    this.bytes, {
    required String filename,
    this.field = 'file',
    this.contentType,
    this.fields = const <String, String>{},
  }) : _filename = filename,
       path = null,
       _open = null,
       _length = null;

  /// The file at [path] on the device, read as it is sent, so a large one
  /// is never held in memory. The server is told its own name unless
  /// [filename] gives another.
  ///
  /// ```dart
  /// await server.upload('/videos', Upload.file(picked.path, contentType: 'video/mp4'), onProgress: sent.set);
  /// ```
  ///
  /// Not available on the web, which has no files by path: send bytes
  /// there.
  const Upload.file(
    String this.path, {
    String? filename,
    this.field = 'file',
    this.contentType,
    this.fields = const <String, String>{},
  }) : bytes = const <int>[],
       _filename = filename,
       _open = null,
       _length = null;

  /// A file that arrives in pieces from somewhere else, such as the camera
  /// or another server. [open] is called each time it is sent, and
  /// [length] is how many bytes it will give.
  const Upload.stream(
    Stream<List<int>> Function() open, {
    required int length,
    required String filename,
    this.field = 'file',
    this.contentType,
    this.fields = const <String, String>{},
  }) : bytes = const <int>[],
       _filename = filename,
       path = null,
       _open = open,
       _length = length;

  /// The contents of the file, when it was given as bytes. Empty for a
  /// file by path or in pieces: [read] gives the contents of any of them.
  final List<int> bytes;

  /// Where the file is on the device, when it was given by path.
  final String? path;

  final String? _filename;
  final Stream<List<int>> Function()? _open;
  final int? _length;

  /// The name the server is told the file has, such as `photo.jpg`.
  String get filename => _filename ?? path!.split(RegExp(r'[/\\]')).last;

  /// The contents, from the start, as they are asked for.
  Stream<List<int>> open() {
    final String? path = this.path;
    if (path != null) {
      return openFile(path);
    }
    return _open?.call() ?? Stream<List<int>>.value(bytes);
  }

  /// The bytes from [start] up to [end], for a file sent in parts. A file
  /// by path is read there and nowhere else; one that arrives in pieces is
  /// opened again and read up to [end].
  Future<Uint8List> part(int start, int end) async {
    final String? path = this.path;
    final BytesBuilder out = BytesBuilder(copy: false);
    if (path != null) {
      await for (final List<int> chunk in openFile(path, start, end)) {
        out.add(chunk);
      }
      return out.takeBytes();
    }
    final Stream<List<int>> Function()? open = _open;
    if (open == null) {
      return Uint8List.fromList(bytes.sublist(start, end));
    }
    int at = 0;
    await for (final List<int> chunk in open()) {
      final int from = math.max(start - at, 0);
      final int to = math.min(end - at, chunk.length);
      if (to > from) {
        out.add(chunk.sublist(from, to));
      }
      at += chunk.length;
      if (at >= end) {
        break;
      }
    }
    return out.takeBytes();
  }

  /// How many bytes the file holds.
  Future<int> size() async {
    final String? path = this.path;
    return path != null ? fileLength(path) : _length ?? bytes.length;
  }

  /// The whole contents at once. For a stand-in server and for tests; over
  /// the network the file is sent piece by piece.
  Future<List<int>> read() async => <int>[await for (final List<int> chunk in open()) ...chunk];

  /// The name of the form field that carries the file.
  final String field;

  /// The kind of file, such as `image/jpeg`. Without it the server is told
  /// `application/octet-stream`.
  final String? contentType;

  /// Other fields of the form, sent beside the file.
  final Map<String, String> fields;
}

final http.Client _client = http.Client();

int _callsUnderWay = 0;
final List<void Function(int underWay)> _callWatchers = <void Function(int underWay)>[];

void _callsNow(int change) {
  _callsUnderWay += change;
  for (final void Function(int underWay) told in List<void Function(int)>.of(_callWatchers)) {
    told(_callsUnderWay);
  }
}

/// Tells [listener] how many calls to servers are under way, over every
/// [Api], each time that changes. What it returns stops the telling.
///
/// This is for what has to know that the app is in the middle of something:
/// `featherline_background` asks the system for a little more time when the
/// app is left while a call is still under way. An app seldom needs it.
void Function() onCallsUnderWay(void Function(int underWay) listener) {
  _callWatchers.add(listener);
  return () => _callWatchers.remove(listener);
}

/// Sends [request] over the network.
///
/// A download whose connection is lost goes on from where it stopped, up
/// to three times in one call, when the server can give the rest of the
/// same file; see [Api.download].
Future<Reply> overNetwork(Request request, {Duration timeout = const Duration(seconds: 30)}) async {
  for (int tries = 1; ; tries++) {
    try {
      return await _overNetwork(request, timeout);
    } on Offline {
      final String? saveTo = request.saveTo;
      // Only a download that left something to go on from is tried again.
      if (saveTo == null || !request.resume || tries >= 3 || partOf(saveTo) == null) {
        rethrow;
      }
      if (request.cancel?.isCancelled ?? false) {
        dropPart(saveTo);
        throw const Cancelled();
      }
      await Future<void>.delayed(Duration(milliseconds: 300 * tries));
    }
  }
}

Future<Reply> _overNetwork(Request request, Duration timeout) async {
  final Future<void>? stop = request.cancel?._done.future;
  final Upload? upload = request.upload;
  final String? saveTo = request.saveTo;
  // What an earlier try left of this download: the rest is asked for, of
  // the same version of the file. A try that may not go on starts clean.
  final ({int bytes, String version})? part = saveTo != null && request.resume ? partOf(saveTo) : null;
  if (saveTo != null && part == null) {
    dropPart(saveTo);
  }
  final http.BaseRequest call;
  if (upload != null) {
    call = await _uploadOf(request, upload, stop);
  } else {
    final http.AbortableRequest plain = http.AbortableRequest(request.method, request.url, abortTrigger: stop)
      ..headers.addAll(request.headers);
    if (part != null) {
      plain.headers['range'] = 'bytes=${part.bytes}-';
      plain.headers['if-range'] = part.version;
    }
    final Object? body = request.body;
    if (body is Uint8List) {
      // Bytes as they are: a part of a file, not JSON.
      plain.headers.putIfAbsent('content-type', () => 'application/octet-stream');
      plain.bodyBytes = body;
    } else if (body != null) {
      plain.headers.putIfAbsent('content-type', () => 'application/json; charset=utf-8');
      plain.body = body is String ? body : jsonEncode(body);
    }
    call = plain;
  }
  final http.Response response;
  FileTarget? file;
  try {
    if (saveTo != null) {
      // A download takes as long as the file is large; only the wait for
      // the answer to begin is held to the timeout.
      final http.StreamedResponse begun = await _client.send(call).timeout(timeout);
      if (begun.statusCode == 416 && part != null) {
        // The part kept is not a part of what the server has now: start
        // over, once.
        await begun.stream.drain<void>();
        dropPart(saveTo);
        return await _overNetwork(request, timeout);
      }
      if (begun.statusCode >= 300) {
        // A refusal is read like any other answer, and nothing is saved.
        response = await http.Response.fromStream(begun).timeout(timeout);
      } else {
        // 206 is the rest of the file, after what is kept; anything else
        // is the whole of it, from its beginning.
        final bool rest = part != null && begun.statusCode == 206;
        final FileTarget target = file = startFile(saveTo, after: rest);
        // What the server calls this version: what a later try asks the
        // rest of. A server that names none cannot be asked for a rest.
        final bool ranges = (begun.headers['accept-ranges'] ?? '').toLowerCase() != 'none';
        target.versionIs(
          !request.resume || !ranges
              ? null
              : (rest ? part.version : begun.headers['etag'] ?? begun.headers['last-modified']),
        );
        final int before = rest ? part.bytes : 0;
        final int? length = begun.contentLength;
        final int? total = length == null ? null : before + length;
        int arrived = before;
        await for (final List<int> chunk in begun.stream) {
          await target.add(chunk);
          arrived += chunk.length;
          if (total != null && total > 0) {
            request.onProgress?.call(arrived / total);
          }
        }
        await target.commit();
        file = null;
        request.onProgress?.call(1);
        return Reply(begun.statusCode, null, begun.headers);
      }
    } else {
      // An upload takes as long as the file is large; only the wait for the
      // answer after it is held to the timeout.
      final Future<http.Response> answer = http.Response.fromStream(await _client.send(call));
      response = upload == null ? await answer.timeout(timeout) : await answer;
    }
  } on http.RequestAbortedException {
    // Given up on: nothing is kept, not even what an earlier try left.
    await file?.abort();
    if (saveTo != null) {
      dropPart(saveTo);
    }
    throw const Cancelled();
  } on http.ClientException catch (error) {
    // The connection was lost: what arrived is kept when the rest of the
    // same file can be asked for later, and removed when it cannot.
    await (file != null && file.canGoOn ? file.keep() : file?.abort());
    throw Offline(error);
  } on TimeoutException catch (error) {
    await (file != null && file.canGoOn ? file.keep() : file?.abort());
    throw Offline(error);
  } on Object {
    // The disk, most likely: full, or the folder cannot be written.
    await file?.abort();
    rethrow;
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

/// The form request for [upload], which reports to `onProgress` as its
/// bytes are handed to the connection.
Future<http.BaseRequest> _uploadOf(Request request, Upload upload, Future<void>? stop) async {
  final String? kind = upload.contentType;
  final http.MultipartRequest form = http.MultipartRequest(request.method, request.url)
    ..fields.addAll(upload.fields)
    ..files.add(
      // Read as it is sent: a file by path is never whole in memory.
      http.MultipartFile(
        upload.field,
        upload.open(),
        await upload.size(),
        filename: upload.filename,
        contentType: kind == null ? null : MediaType.parse(kind),
      ),
    );
  final int total = form.contentLength;
  final http.ByteStream parts = form.finalize();
  final http.AbortableStreamedRequest call =
      http.AbortableStreamedRequest(request.method, request.url, abortTrigger: stop)
        ..headers.addAll(request.headers)
        ..headers.addAll(form.headers)
        ..contentLength = total;
  int sent = 0;
  parts.listen(
    (List<int> chunk) {
      call.sink.add(chunk);
      sent += chunk.length;
      request.onProgress?.call(total == 0 ? 1 : sent / total);
    },
    onError: call.sink.addError,
    onDone: call.sink.close,
    cancelOnError: true,
  );
  return call;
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
  ///
  /// With [cancel], calling it stops the request and this fails with
  /// [Cancelled].
  Future<Reply> send(
    String method,
    String path, {
    Map<String, Object?>? query,
    Object? body,
    Map<String, String>? headers,
    Cancel? cancel,
    Upload? upload,
    String? saveTo,
    void Function(double sent)? onProgress,
    bool resume = true,
  }) async {
    // In a debug build the call is noted for Quill, the inspector.
    QuillCall? note;
    assert(() {
      note = quillNoteCall(method, _url(path, query).toString());
      return true;
    }());
    final QuillCall? noted = note;
    if (noted == null) {
      return _send(method, path, query, body, headers, cancel, upload, saveTo, onProgress, null, resume);
    }
    try {
      final Reply reply = await _send(
        method,
        path,
        query,
        body,
        headers,
        cancel,
        upload,
        saveTo,
        onProgress,
        noted,
        resume,
      );
      noted.done(reply.status);
      return reply;
    } on Object catch (error) {
      noted.failed(error);
      rethrow;
    }
  }

  Future<Reply> _send(
    String method,
    String path,
    Map<String, Object?>? query,
    Object? body,
    Map<String, String>? headers,
    Cancel? cancel,
    Upload? upload,
    String? saveTo,
    void Function(double sent)? onProgress,
    QuillCall? note,
    bool resume,
  ) async {
    _callsNow(1);
    try {
      return await _sendOne(method, path, query, body, headers, cancel, upload, saveTo, onProgress, note, resume);
    } finally {
      _callsNow(-1);
    }
  }

  Future<Reply> _sendOne(
    String method,
    String path,
    Map<String, Object?>? query,
    Object? body,
    Map<String, String>? headers,
    Cancel? cancel,
    Upload? upload,
    String? saveTo,
    void Function(double sent)? onProgress,
    QuillCall? note,
    bool resume,
  ) async {
    if (cancel != null && cancel.isCancelled) {
      throw const Cancelled();
    }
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
      upload: upload,
      saveTo: saveTo,
      cancel: cancel,
      onProgress: onProgress,
      resume: resume,
    );
    final Transport? transport = _transport;
    Reply reply;
    try {
      final Future<Reply> answer = transport == null ? overNetwork(request, timeout: timeout) : transport(request);
      // A stand-in does not know about cancelling, so the wait is ended here
      // too; over the network the connection itself is closed as well.
      reply = cancel == null ? await answer : await _unlessCancelled(answer, cancel);
    } on TimeoutException catch (error) {
      throw Offline(error);
    }
    // The server answered: the status is known even if it is a refusal.
    note?.status = reply.status;
    if (upload != null && transport != null) {
      // A stand-in takes the file at once.
      onProgress?.call(1);
    }
    if (saveTo != null && transport != null && reply.status < 300) {
      // A stand-in answers with the contents; they are saved here.
      final Object? contents = reply.body;
      final FileTarget file = startFile(saveTo);
      try {
        await file.add(switch (contents) {
          null => const <int>[],
          final List<int> bytes => bytes,
          final String text => utf8.encode(text),
          _ => utf8.encode(jsonEncode(contents)),
        });
        await file.commit();
      } on Object {
        await file.abort();
        rethrow;
      }
      onProgress?.call(1);
      reply = Reply(reply.status, null, reply.headers);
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

  /// The answer, or [Cancelled] if [cancel] is called first. Whichever comes
  /// second is dropped without a trace.
  static Future<Reply> _unlessCancelled(Future<Reply> answer, Cancel cancel) {
    final Completer<Reply> first = Completer<Reply>();
    answer.then(
      (Reply reply) {
        if (!first.isCompleted) {
          first.complete(reply);
        }
      },
      onError: (Object error, StackTrace stack) {
        if (!first.isCompleted) {
          first.completeError(error, stack);
        }
      },
    );
    cancel._done.future.then((_) {
      if (!first.isCompleted) {
        first.completeError(const Cancelled());
      }
    });
    return first.future;
  }

  T _read<T>(Reply reply, Shape<T>? shape) => shape == null ? reply.body as T : shape.fromJson(reply.body);

  /// Fetches [path] and reads the answer with [shape], or as plain JSON
  /// without one.
  Future<T> get<T>(
    String path, {
    Map<String, Object?>? query,
    Shape<T>? shape,
    Map<String, String>? headers,
    Cancel? cancel,
  }) async => _read(await send('GET', path, query: query, headers: headers, cancel: cancel), shape);

  /// Sends a file to [path] as a form, and reads the answer with [shape].
  ///
  /// ```dart
  /// final sent = state(0.0);
  ///
  /// final Photo photo = await server.upload(
  ///   '/photos',
  ///   Upload(bytes, filename: 'cat.jpg', contentType: 'image/jpeg', fields: {'album': 'pets'}),
  ///   onProgress: sent.set,
  ///   shape: photoShape,
  /// );
  /// ```
  ///
  /// [onProgress] is told how much has been sent, from 0 to 1, which a
  /// screen can show by reading the state it sets. [cancel] stops the
  /// upload. The api's timeout covers the wait for the answer, not the
  /// sending, which takes as long as the file is large.
  Future<T> upload<T>(
    String path,
    Upload file, {
    String method = 'POST',
    Map<String, Object?>? query,
    Shape<T>? shape,
    void Function(double sent)? onProgress,
    Cancel? cancel,
  }) async =>
      _read(await send(method, path, query: query, upload: file, onProgress: onProgress, cancel: cancel), shape);

  /// Sends a file in parts to a server that takes one that way, so an
  /// upload that stops goes on from where it stopped. Gives the address
  /// the server keeps the file at.
  ///
  /// ```dart
  /// final sending = stored<String?>('video.sending', null);   // where an upload is, across starts
  /// final sent = state(0.0);
  ///
  /// await server.uploadInParts(
  ///   '/files',
  ///   Upload.file(picked.path, contentType: 'video/mp4'),
  ///   from: sending(),
  ///   onStart: sending.set,
  ///   onProgress: sent.set,
  /// );
  /// sending.set(null);
  /// ```
  ///
  /// The server speaks [tus](https://tus.io), the open protocol for this
  /// (version 1.0.0, with its creation extension): many storage services
  /// and servers do, and there are libraries for the rest. A server that
  /// only takes a form wants [upload].
  ///
  /// The file goes up [part] bytes at a time. When the connection is lost
  /// the server is asked how much it has, and the rest is sent: up to
  /// three times in this call. To go on after the app was closed, keep
  /// what [onStart] is told (the file's address at the server) and give it
  /// back as [from]: the next call sends only what is missing. If the
  /// server no longer has it, the upload starts over.
  ///
  /// [about] is sent along as the file's description, beside its name and
  /// kind. [onProgress] is told how much the server has, from 0 to 1,
  /// after each part. [cancel] stops it; what was sent stays at the
  /// server, and a later call with [from] goes on.
  Future<String> uploadInParts(
    String path,
    Upload file, {
    String? from,
    void Function(String place)? onStart,
    int part = 5 * 1024 * 1024,
    Map<String, String> about = const <String, String>{},
    void Function(double sent)? onProgress,
    Cancel? cancel,
  }) async {
    assert(part > 0, 'A part holds at least one byte');
    const Map<String, String> tus = <String, String>{'tus-resumable': '1.0.0'};
    final int size = await file.size();

    // How much the server has of the upload at [place]: null when it has
    // none of it any more.
    Future<int?> has(String place) async {
      try {
        final Reply reply = await send('HEAD', place, headers: tus, cancel: cancel);
        return int.tryParse(reply.headers['upload-offset'] ?? '');
      } on Rejected {
        return null;
      }
    }

    Future<String> start() async {
      final String? kind = file.contentType;
      final Reply reply = await send(
        'POST',
        path,
        headers: <String, String>{
          ...tus,
          'upload-length': '$size',
          'upload-metadata': <String>[
            for (final MapEntry<String, String> entry in <String, String>{
              'filename': file.filename,
              'filetype': ?kind,
              ...about,
            }.entries)
              '${entry.key} ${base64.encode(utf8.encode(entry.value))}',
          ].join(','),
        },
        cancel: cancel,
      );
      final String? location = reply.headers['location'];
      if (location == null || location.isEmpty) {
        throw ServerError(reply.status, 'The server did not say where the upload is kept', reply.body);
      }
      // The address may be given from the server's root or in full.
      final String place = _url(path, null).resolve(location).toString();
      onStart?.call(place);
      return place;
    }

    int tries = 0;
    // Tried again when there is no connection, a little later each time.
    Future<T> patiently<T>(Future<T> Function() work) async {
      while (true) {
        try {
          return await work();
        } on Offline {
          if (++tries > 3) {
            rethrow;
          }
          await Future<void>.delayed(Duration(milliseconds: 300 * tries));
        }
      }
    }

    String? place = from;
    int? offset = place == null ? null : await patiently(() => has(place!));
    if (place == null || offset == null) {
      place = await patiently(start);
      offset = 0;
    }
    tries = 0;
    bool lost = false;
    bool startedOver = false;
    while (offset! < size || lost) {
      if (lost) {
        // The connection went, or the server and the app disagree: the
        // server says how much it has.
        final int? there;
        try {
          there = await has(place!);
        } on Offline {
          if (++tries > 3) {
            rethrow;
          }
          await Future<void>.delayed(Duration(milliseconds: 300 * tries));
          continue;
        }
        lost = false;
        if (there == null) {
          if (startedOver) {
            throw const Rejected('The server does not keep the upload');
          }
          startedOver = true;
          place = await patiently(start);
          offset = 0;
        } else {
          offset = there;
        }
        continue;
      }
      onProgress?.call(size == 0 ? 1 : offset / size);
      final int end = math.min(offset + part, size);
      final Uint8List bytes = await file.part(offset, end);
      try {
        final Reply reply = await send(
          'PATCH',
          place!,
          headers: <String, String>{
            ...tus,
            'upload-offset': '$offset',
            'content-type': 'application/offset+octet-stream',
          },
          body: bytes,
          cancel: cancel,
        );
        offset = int.tryParse(reply.headers['upload-offset'] ?? '') ?? end;
        tries = 0;
      } on Offline {
        if (++tries > 3) {
          rethrow;
        }
        await Future<void>.delayed(Duration(milliseconds: 300 * tries));
        lost = true;
      } on Rejected {
        // The server has another count than the app, or has let go of it.
        if (++tries > 3) {
          rethrow;
        }
        lost = true;
      }
    }
    onProgress?.call(1);
    return place!;
  }

  /// Saves what [path] answers with to the file [to] on the device, as it
  /// arrives, so a large one is never held in memory.
  ///
  /// ```dart
  /// final got = state(0.0);
  ///
  /// await server.download('/exports/7', to: '$folder/export.zip', onProgress: got.set);
  /// ```
  ///
  /// [onProgress] is told how much has arrived, from 0 to 1, when the
  /// server says how large the file is, and 1 at the end either way.
  /// [cancel] stops it. The file appears under its name only when all of
  /// it is there: until then it is `<to>.part`. The api's timeout covers
  /// the wait for the answer to begin, not the download itself.
  ///
  /// ## A download that stops goes on from where it stopped
  ///
  /// When the connection is lost halfway, what arrived is kept, and the
  /// rest is asked for: up to three times in this call, and again by the
  /// next call to the same [to], which picks up what the last one left.
  /// [onProgress] starts from what is already there.
  ///
  /// This needs a server that can give a part of a file and says which
  /// version it is giving (`ETag` or `Last-Modified`, as file servers and
  /// storage services do). If the file has changed since, the server
  /// sends all of it and the download starts over. With a server that
  /// cannot, with [resume] false, or when [cancel] stops it, nothing is
  /// kept and the next download starts from the beginning.
  ///
  /// What is kept is `<to>.part` and a small `<to>.part.of` beside it.
  /// Both go when the download finishes; a download never tried again
  /// leaves them, for the app to remove.
  ///
  /// Where the file goes is the app's to say; `path_provider` names the
  /// folders a device offers. Not available on the web.
  Future<void> download(
    String path, {
    required String to,
    String method = 'GET',
    Map<String, Object?>? query,
    Map<String, String>? headers,
    void Function(double arrived)? onProgress,
    Cancel? cancel,
    bool resume = true,
  }) async {
    await send(
      method,
      path,
      query: query,
      // Whatever the file is, not only JSON.
      headers: <String, String>{'accept': '*/*', ...?headers},
      saveTo: to,
      onProgress: onProgress,
      cancel: cancel,
      resume: resume,
    );
  }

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
  Future<T> post<T>(String path, {Object? body, Map<String, Object?>? query, Shape<T>? shape, Cancel? cancel}) async =>
      _read(await send('POST', path, query: query, body: body, cancel: cancel), shape);

  /// Sends a PUT to [path] with [body] as JSON, and reads the answer through
  /// [shape] when one is given.
  Future<T> put<T>(String path, {Object? body, Map<String, Object?>? query, Shape<T>? shape, Cancel? cancel}) async =>
      _read(await send('PUT', path, query: query, body: body, cancel: cancel), shape);

  /// Sends a PATCH to [path] with [body] as JSON, and reads the answer through
  /// [shape] when one is given.
  Future<T> patch<T>(String path, {Object? body, Map<String, Object?>? query, Shape<T>? shape, Cancel? cancel}) async =>
      _read(await send('PATCH', path, query: query, body: body, cancel: cancel), shape);

  /// Sends a DELETE to [path], and reads the answer through [shape] when one is
  /// given.
  Future<T> delete<T>(
    String path, {
    Object? body,
    Map<String, Object?>? query,
    Shape<T>? shape,
    Cancel? cancel,
  }) async => _read(await send('DELETE', path, query: query, body: body, cancel: cancel), shape);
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
