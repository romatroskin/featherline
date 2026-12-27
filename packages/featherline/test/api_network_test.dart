// The server client over a real connection, against a server on this
// machine: cancelling, and sending a file.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:featherline/core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late HttpServer local;
  late Api server;
  final seen = <String>[];
  var closedEarly = 0;
  Completer<void> hold = Completer<void>();

  setUp(() async {
    seen.clear();
    closedEarly = 0;
    hold = Completer<void>();
    local = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server = api('http://127.0.0.1:${local.port}');
    local.listen((HttpRequest request) async {
      seen.add('${request.method} ${request.uri.path}');
      if (request.uri.path == '/slow') {
        // Answers only when told to, or never.
        unawaited(request.response.done.catchError((Object _) => closedEarly++));
        await hold.future;
        request.response
          ..headers.contentType = ContentType.json
          ..write('{"ok":true}');
        await request.response.close();
        return;
      }
      if (request.uri.path == '/photos') {
        final List<int> bytes = await request.fold<List<int>>(
          <int>[],
          (List<int> all, List<int> part) => all..addAll(part),
        );
        final String body = latin1.decode(bytes);
        request.response
          ..headers.contentType = ContentType.json
          ..write(
            jsonEncode(<String, Object?>{
              'type': request.headers.contentType?.mimeType,
              'length': bytes.length,
              'hasFile': body.contains('filename="cat.jpg"'),
              'fileType': body.contains('content-type: image/jpeg'),
              'album': body.contains('name="album"') && body.contains('pets'),
              'auth': request.headers.value('authorization'),
            }),
          );
        await request.response.close();
        return;
      }
      request.response
        ..headers.contentType = ContentType.json
        ..write('{"hello":"there"}');
      await request.response.close();
    });
  });

  tearDown(() async {
    if (!hold.isCompleted) {
      hold.complete();
    }
    await local.close(force: true);
  });

  test('an ordinary request still works', () async {
    expect(await server.get<Object?>('/hello'), {'hello': 'there'});
  });

  test('cancelling stops the wait with Cancelled, and nothing arrives later', () async {
    final cancel = Cancel();
    Object? failure;
    Object? answer;
    final Future<void> waiting = server
        .get<Object?>('/slow', cancel: cancel)
        .then<void>((Object? value) => answer = value, onError: (Object error) => failure = error);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(seen, ['GET /slow']);
    expect(cancel.isCancelled, false);

    cancel();
    await waiting;
    expect(failure, isA<Cancelled>());
    expect(cancel.isCancelled, true);

    // The server answering afterwards changes nothing.
    hold.complete();
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(answer, null);
  });

  test('a request given a cancel that was already used is not sent', () async {
    final cancel = Cancel()..call();
    await expectLater(server.get<Object?>('/hello', cancel: cancel), throwsA(isA<Cancelled>()));
    expect(seen, isEmpty);
  });

  test('one cancel stops several requests, and calling it twice is harmless', () async {
    final cancel = Cancel();
    final failures = <Object>[];
    final Future<void> first = server.get<Object?>('/slow', cancel: cancel).then<void>((_) {}, onError: failures.add);
    final Future<void> second = server.post<Object?>('/slow', cancel: cancel).then<void>((_) {}, onError: failures.add);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    cancel();
    cancel();
    await Future.wait([first, second]);
    expect(failures, [isA<Cancelled>(), isA<Cancelled>()]);
  });

  test('a file is sent as a form with its name, its kind and the other fields', () async {
    final progress = <double>[];
    final secure = api('http://127.0.0.1:${local.port}', headers: () => {'Authorization': 'Bearer t'});
    final Object? answer = await secure.upload<Object?>(
      '/photos',
      Upload(
        List<int>.generate(200000, (int i) => i % 251),
        filename: 'cat.jpg',
        contentType: 'image/jpeg',
        fields: const {'album': 'pets'},
      ),
      onProgress: progress.add,
    );
    final Map<String, Object?> told = (answer! as Map<Object?, Object?>).cast<String, Object?>();
    expect(told['type'], 'multipart/form-data');
    expect(told['hasFile'], true);
    expect(told['fileType'], true);
    expect(told['album'], true);
    expect(told['auth'], 'Bearer t');
    expect(told['length'], greaterThan(200000));

    expect(progress, isNotEmpty);
    expect(progress.last, 1);
    for (var i = 1; i < progress.length; i++) {
      expect(progress[i], greaterThanOrEqualTo(progress[i - 1]));
    }
  });
}
