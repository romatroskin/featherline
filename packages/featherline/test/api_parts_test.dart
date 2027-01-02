// A file sent in parts over a real connection, against a server on this
// machine that speaks tus as a storage service would.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:featherline/core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late HttpServer local;
  late Api server;
  late Directory folder;
  final List<int> big = List<int>.generate(300000, (int i) => i % 251);
  final List<String> asked = <String>[];
  // What the server keeps: each upload's bytes, how long it will be, and
  // what it was told about it.
  final Map<String, List<int>> kept = <String, List<int>>{};
  final Map<String, int> lengths = <String, int>{};
  final Map<String, Map<String, String>> told = <String, Map<String, String>>{};
  // Faults, each used up as it happens.
  int cutNextPart = 0;
  int failNextPart = 0;

  setUp(() async {
    asked.clear();
    kept.clear();
    lengths.clear();
    told.clear();
    cutNextPart = 0;
    failNextPart = 0;
    folder = await Directory.systemTemp.createTemp('featherline_parts');
    local = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server = api('http://127.0.0.1:${local.port}');
    local.listen((HttpRequest request) async {
      final HttpResponse response = request.response;
      final String path = request.uri.path;
      final String? offset = request.headers.value('upload-offset');
      asked.add('${request.method} $path${offset == null ? '' : ' @$offset'}');
      if (request.headers.value('tus-resumable') != '1.0.0') {
        response.statusCode = 412;
        await response.close();
        return;
      }
      response.headers.set('tus-resumable', '1.0.0');
      if (request.method == 'POST' && path == '/files') {
        final String id = '${kept.length + 1}';
        kept[id] = <int>[];
        lengths[id] = int.parse(request.headers.value('upload-length')!);
        told[id] = <String, String>{
          for (final String pair in (request.headers.value('upload-metadata') ?? '').split(','))
            if (pair.contains(' ')) pair.split(' ').first: utf8.decode(base64.decode(pair.split(' ').last)),
        };
        response
          ..statusCode = 201
          // From the server's root, as most give it.
          ..headers.set('location', '/files/$id');
        await response.close();
        return;
      }
      final String id = path.split('/').last;
      final List<int>? bytes = kept[id];
      if (bytes == null) {
        response.statusCode = 404;
        await response.close();
        return;
      }
      if (request.method == 'HEAD') {
        response
          ..statusCode = 200
          ..headers.set('upload-offset', '${bytes.length}')
          ..headers.set('upload-length', '${lengths[id]}');
        await response.close();
        return;
      }
      if (request.method == 'PATCH') {
        final List<int> part = await request.fold<List<int>>(
          <int>[],
          (List<int> all, List<int> more) => all..addAll(more),
        );
        if (int.parse(offset!) != bytes.length) {
          response.statusCode = 409;
          await response.close();
          return;
        }
        if (failNextPart > 0) {
          failNextPart--;
          response.statusCode = 500;
          await response.close();
          return;
        }
        if (cutNextPart > 0) {
          // Half of it arrived, and then the connection was gone.
          cutNextPart--;
          bytes.addAll(part.sublist(0, part.length ~/ 2));
          (await response.detachSocket(writeHeaders: false)).destroy();
          return;
        }
        bytes.addAll(part);
        response
          ..statusCode = 204
          ..headers.set('upload-offset', '${bytes.length}');
        await response.close();
        return;
      }
      response.statusCode = 405;
      await response.close();
    });
  });

  tearDown(() async {
    await local.close(force: true);
    await folder.delete(recursive: true);
  });

  test('a file goes up part by part, with its name, its kind and what it is about', () async {
    final List<double> progress = <double>[];
    final List<String> started = <String>[];
    final String place = await server.uploadInParts(
      '/files',
      Upload(big, filename: 'roast.mp4', contentType: 'video/mp4'),
      part: 100000,
      about: const <String, String>{'album': 'Kestrel'},
      onStart: started.add,
      onProgress: progress.add,
    );
    expect(place, 'http://127.0.0.1:${local.port}/files/1');
    expect(started, <String>[place]);
    expect(kept['1'], big);
    expect(told['1'], <String, String>{'filename': 'roast.mp4', 'filetype': 'video/mp4', 'album': 'Kestrel'});
    expect(asked, <String>['POST /files', 'PATCH /files/1 @0', 'PATCH /files/1 @100000', 'PATCH /files/1 @200000']);
    expect(progress.first, 0);
    expect(progress.last, 1);
    expect(progress, orderedEquals(<double>[...progress]..sort()));
  });

  test('a file on the disk is read a part at a time, and one that comes in pieces too', () async {
    final File file = File('${folder.path}/roast.bin')..writeAsBytesSync(big);
    await server.uploadInParts('/files', Upload.file(file.path), part: 70000);
    expect(kept['1'], big);
    expect(told['1']!['filename'], 'roast.bin');

    Stream<List<int>> pieces() async* {
      for (int at = 0; at < big.length; at += 33333) {
        yield big.sublist(at, at + 33333 > big.length ? big.length : at + 33333);
      }
    }

    await server.uploadInParts(
      '/files',
      Upload.stream(pieces, length: big.length, filename: 'pieces.bin'),
      part: 70000,
    );
    expect(kept['2'], big);
  });

  test('when the connection is lost the server is asked how much it has, and the rest is sent', () async {
    cutNextPart = 1;
    await server.uploadInParts('/files', Upload(big, filename: 'roast.mp4'), part: 100000);
    expect(kept['1'], big);
    // The first part was cut after half of it: the rest goes from there.
    expect(asked, <String>[
      'POST /files',
      'PATCH /files/1 @0',
      'HEAD /files/1',
      'PATCH /files/1 @50000',
      'PATCH /files/1 @150000',
      'PATCH /files/1 @250000',
    ]);
  });

  test('a later call, given where the upload is, sends only what is missing', () async {
    String? where;
    int parts = 0;
    final Upload file = Upload(big, filename: 'roast.mp4');
    // The second part fails: the call ends, as it would when the app is closed.
    await expectLater(
      server.uploadInParts(
        '/files',
        file,
        part: 100000,
        onStart: (String place) => where = place,
        onProgress: (double sent) {
          if (++parts == 2) {
            failNextPart = 1;
          }
        },
      ),
      throwsA(isA<ServerError>()),
    );
    expect(where, isNotNull);
    final int had = kept['1']!.length;
    expect(had, 100000);

    asked.clear();
    final List<double> progress = <double>[];
    final String place = await server.uploadInParts(
      '/files',
      file,
      part: 100000,
      from: where,
      onProgress: progress.add,
    );
    expect(place, where);
    expect(kept['1'], big);
    expect(asked.first, 'HEAD /files/1');
    expect(asked[1], 'PATCH /files/1 @$had');
    expect(asked, isNot(contains('POST /files')));
    expect(progress.first, closeTo(had / big.length, 0.001));
  });

  test('when the server no longer has it, the upload starts over and says where it now is', () async {
    final List<String> started = <String>[];
    final String place = await server.uploadInParts(
      '/files',
      Upload(big, filename: 'roast.mp4'),
      part: 150000,
      from: 'http://127.0.0.1:${local.port}/files/gone',
      onStart: started.add,
    );
    expect(place, 'http://127.0.0.1:${local.port}/files/1');
    expect(started, <String>[place]);
    expect(kept['1'], big);
    expect(asked.take(2), <String>['HEAD /files/gone', 'POST /files']);
  });

  test('an empty file is made at the server and nothing more is sent', () async {
    final List<double> progress = <double>[];
    await server.uploadInParts('/files', const Upload(<int>[], filename: 'empty.txt'), onProgress: progress.add);
    expect(kept['1'], isEmpty);
    expect(asked, <String>['POST /files']);
    expect(progress, <double>[1]);
  });

  test('a cancelled upload stops, and what was sent stays for a later call', () async {
    final Cancel cancel = Cancel();
    String? where;
    await expectLater(
      server.uploadInParts(
        '/files',
        Upload(big, filename: 'roast.mp4'),
        part: 100000,
        cancel: cancel,
        onStart: (String place) => where = place,
        onProgress: (double sent) {
          if (sent > 0.5) {
            cancel();
          }
        },
      ),
      throwsA(isA<Cancelled>()),
    );
    expect(kept['1']!.length, 200000);
    await server.uploadInParts('/files', Upload(big, filename: 'roast.mp4'), part: 100000, from: where);
    expect(kept['1'], big);
  });
}
