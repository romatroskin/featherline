// Files over a real connection, against a server on this machine: sending
// one from the disk, and saving an answer to the disk.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:featherline/core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late HttpServer local;
  late Api server;
  late Directory folder;
  Completer<void> hold = Completer<void>();
  final List<int> big = List<int>.generate(300000, (int i) => i % 251);
  final List<int> other = List<int>.generate(120000, (int i) => i % 7);
  final List<String> asked = <String>[];

  setUp(() async {
    hold = Completer<void>();
    asked.clear();
    folder = await Directory.systemTemp.createTemp('featherline_files');
    local = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server = api('http://127.0.0.1:${local.port}');
    local.listen((HttpRequest request) async {
      final HttpResponse response = request.response;
      switch (request.uri.path) {
        case '/videos':
          final List<int> bytes = await request.fold<List<int>>(
            <int>[],
            (List<int> all, List<int> part) => all..addAll(part),
          );
          final String body = latin1.decode(bytes);
          response
            ..headers.contentType = ContentType.json
            ..write(
              jsonEncode(<String, Object?>{
                'length': bytes.length,
                'name': RegExp('filename="([^"]+)"').firstMatch(body)?.group(1),
                'whole': body.contains(latin1.decode(big)),
              }),
            );
        case '/files/big':
          response
            ..headers.contentType = ContentType.binary
            ..contentLength = big.length
            ..add(big);
        case '/files/unsized':
          // No length given: sent in chunks.
          response
            ..headers.contentType = ContentType.binary
            ..add(big.sublist(0, 1000));
        case '/files/missing':
          response
            ..statusCode = 404
            ..headers.contentType = ContentType.json
            ..write('{"message":"No such export"}');
        case '/files/slow':
          response
            ..headers.contentType = ContentType.binary
            ..contentLength = big.length
            ..add(big.sublist(0, 50000));
          await response.flush();
          unawaited(response.done.catchError((Object _) => response));
          await hold.future;
        case '/files/flaky' || '/files/stubborn' || '/files/changed':
          // A file server that can give the rest of a file, and says which
          // version it gives. `flaky` hangs up after every 100000 bytes,
          // `stubborn` after 50000 for its first three calls, and `changed`
          // has another version of the file than the part that is kept.
          asked.add(request.headers.value('range') ?? 'all');
          final String version = request.uri.path == '/files/changed' ? '"v2"' : '"v1"';
          final List<int> whole = request.uri.path == '/files/changed' ? other : big;
          final RegExpMatch? range = RegExp(r'bytes=(\d+)-').firstMatch(request.headers.value('range') ?? '');
          final bool rest = range != null && request.headers.value('if-range') == version;
          final int from = rest ? int.parse(range[1]!) : 0;
          final bool cut = switch (request.uri.path) {
            '/files/flaky' => whole.length - from > 100000,
            '/files/stubborn' => asked.length <= 3,
            _ => false,
          };
          final Socket socket = await response.detachSocket(writeHeaders: false);
          socket
            ..write(rest ? 'HTTP/1.1 206 Partial Content\r\n' : 'HTTP/1.1 200 OK\r\n')
            ..write('content-type: application/octet-stream\r\netag: $version\r\naccept-ranges: bytes\r\n')
            ..write(rest ? 'content-range: bytes $from-${whole.length - 1}/${whole.length}\r\n' : '')
            ..write('content-length: ${whole.length - from}\r\n\r\n')
            ..add(
              cut
                  ? whole.sublist(from, from + (request.uri.path == '/files/stubborn' ? 50000 : 100000))
                  : whole.sublist(from),
            );
          await socket.flush();
          socket.destroy();
          return;
        case '/files/cut':
          // Says how much is coming, sends part of it, and hangs up.
          final Socket socket = await response.detachSocket(writeHeaders: false);
          socket
            ..write('HTTP/1.1 200 OK\r\ncontent-type: application/octet-stream\r\n')
            ..write('content-length: ${big.length}\r\n\r\n')
            ..add(big.sublist(0, 50000));
          await socket.flush();
          socket.destroy();
          return;
        default:
          response.statusCode = 500;
      }
      await response.close().catchError((Object _) {});
    });
  });

  tearDown(() async {
    if (!hold.isCompleted) {
      hold.complete();
    }
    await local.close(force: true);
    await folder.delete(recursive: true);
  });

  List<String> names() => folder.listSync().map((FileSystemEntity e) => e.uri.pathSegments.last).toList()..sort();

  test('a file is sent from the disk under its own name, with progress', () async {
    final File video = File('${folder.path}/holiday.mp4')..writeAsBytesSync(big);
    final progress = <double>[];
    final Object? answer = await server.upload<Object?>(
      '/videos',
      Upload.file(video.path, contentType: 'video/mp4'),
      onProgress: progress.add,
    );
    final Map<String, Object?> told = (answer! as Map<Object?, Object?>).cast<String, Object?>();
    expect(told['name'], 'holiday.mp4');
    expect(told['whole'], true);
    expect(progress.length, greaterThan(2), reason: 'sent in pieces, not in one');
    expect(progress.last, 1);
    expect(Upload.file(video.path, filename: 'trip.mp4').filename, 'trip.mp4');
    expect(await Upload.file(video.path).size(), big.length);
  });

  test('a file that arrives in pieces is sent as they come', () async {
    Stream<List<int>> pieces() async* {
      for (var from = 0; from < big.length; from += 100000) {
        yield big.sublist(from, from + 100000);
      }
    }

    final Object? answer = await server.upload<Object?>(
      '/videos',
      Upload.stream(pieces, length: big.length, filename: 'camera.raw'),
    );
    final Map<String, Object?> told = (answer! as Map<Object?, Object?>).cast<String, Object?>();
    expect(told['name'], 'camera.raw');
    expect(told['whole'], true);
  });

  test('a missing file fails the upload, and nothing is sent', () async {
    await expectLater(
      server.upload<Object?>('/videos', Upload.file('${folder.path}/nowhere.mp4')),
      throwsA(isA<FileSystemException>()),
    );
  });

  test('a download is saved to its file as it arrives, with progress', () async {
    final String to = '${folder.path}/exports/export.bin';
    final progress = <double>[];
    await server.download('/files/big', to: to, onProgress: progress.add);
    expect(File(to).readAsBytesSync(), big);
    // The folder was made, and nothing half-done is left beside the file.
    expect(Directory('${folder.path}/exports').listSync(), hasLength(1));
    expect(progress.last, 1);
    for (var i = 1; i < progress.length; i++) {
      expect(progress[i], greaterThanOrEqualTo(progress[i - 1]));
    }
  });

  test('when the server does not say how large it is, progress is told once, at the end', () async {
    final String to = '${folder.path}/unsized.bin';
    final progress = <double>[];
    await server.download('/files/unsized', to: to, onProgress: progress.add);
    expect(File(to).lengthSync(), 1000);
    expect(progress, [1]);
  });

  test('a refusal saves nothing and says what the server said', () async {
    final String to = '${folder.path}/export.bin';
    await expectLater(
      server.download('/files/missing', to: to),
      throwsA(isA<ServerError>().having((ServerError e) => e.message, 'message', 'No such export')),
    );
    expect(names(), isEmpty);
  });

  test('a download that is cancelled leaves no file and no half of one', () async {
    final String to = '${folder.path}/export.bin';
    final cancel = Cancel();
    final progress = <double>[];
    final Future<void> saving = server.download('/files/slow', to: to, cancel: cancel, onProgress: progress.add);
    Object? failure;
    unawaited(saving.then<void>((_) {}, onError: (Object error) => failure = error));
    // Wait until some of it has arrived.
    for (var i = 0; i < 100 && progress.isEmpty; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    expect(progress, isNotEmpty);
    expect(names(), ['export.bin.part']);
    cancel();
    for (var i = 0; i < 100 && (failure == null || names().isNotEmpty); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    expect(failure, isA<Cancelled>());
    expect(names(), isEmpty);
  });

  test('a connection lost halfway is Offline, and leaves no half of a file', () async {
    final String to = '${folder.path}/export.bin';
    await expectLater(server.download('/files/cut', to: to), throwsA(isA<Offline>()));
    expect(names(), isEmpty);
  });

  test('a file already there is replaced only by a whole new one', () async {
    final File old = File('${folder.path}/export.bin')..writeAsStringSync('old');
    await expectLater(server.download('/files/cut', to: old.path), throwsA(isA<Offline>()));
    expect(old.readAsStringSync(), 'old');
    await server.download('/files/big', to: old.path);
    expect(old.lengthSync(), big.length);
  });

  test('what listens is told how many calls are under way, and when there are none', () async {
    final List<int> told = <int>[];
    final void Function() stop = onCallsUnderWay(told.add);
    await Future.wait(<Future<void>>[
      server.download('/files/big', to: '${folder.path}/one.bin'),
      server.download('/files/big', to: '${folder.path}/two.bin'),
    ]);
    expect(told.first, 1);
    expect(told, contains(2));
    expect(told.last, 0);
    // A call that fails is over too.
    await expectLater(server.download('/files/missing', to: '${folder.path}/no.bin'), throwsA(isA<ServerError>()));
    expect(told.last, 0);
    stop();
    final int heard = told.length;
    await server.download('/files/big', to: '${folder.path}/three.bin');
    expect(told.length, heard);
  });

  group('a download that stops goes on from where it stopped', () {
    test('in the same call, when the server can give the rest', () async {
      final String to = '${folder.path}/export.bin';
      final progress = <double>[];
      await server.download('/files/flaky', to: to, onProgress: progress.add);
      expect(File(to).readAsBytesSync(), big);
      // Asked for all of it once, then twice for the rest of the same file.
      expect(asked, ['all', 'bytes=100000-', 'bytes=200000-']);
      expect(names(), ['export.bin']);
      expect(progress.last, 1);
      for (var i = 1; i < progress.length; i++) {
        expect(progress[i], greaterThanOrEqualTo(progress[i - 1]));
      }
    });

    test('and in the next call, which picks up what the last one left', () async {
      final String to = '${folder.path}/export.bin';
      await expectLater(server.download('/files/stubborn', to: to), throwsA(isA<Offline>()));
      expect(names(), ['export.bin.part', 'export.bin.part.of']);
      expect(File('$to.part').lengthSync(), 150000);
      final int kept = File('$to.part').lengthSync();
      final progress = <double>[];
      await server.download('/files/stubborn', to: to, onProgress: progress.add);
      expect(File(to).readAsBytesSync(), big);
      expect(asked.last, 'bytes=$kept-');
      // It starts from what was already there, not from nothing.
      expect(progress.first, greaterThan(kept / big.length - 0.01));
      expect(names(), ['export.bin']);
    });

    test('a file that changed since is fetched whole, not joined to the old part', () async {
      final String to = '${folder.path}/export.bin';
      await expectLater(server.download('/files/stubborn', to: to), throwsA(isA<Offline>()));
      expect(names(), contains('export.bin.part'));
      // The same place now has another version of the file.
      File('${folder.path}/changed.bin.part').writeAsBytesSync(File('$to.part').readAsBytesSync());
      File('${folder.path}/changed.bin.part.of').writeAsStringSync('"v1"');
      await server.download('/files/changed', to: '${folder.path}/changed.bin');
      expect(File('${folder.path}/changed.bin').readAsBytesSync(), other);
    });

    test('with resume off, or cancelled, nothing is kept', () async {
      final String to = '${folder.path}/export.bin';
      await expectLater(server.download('/files/stubborn', to: to, resume: false), throwsA(isA<Offline>()));
      expect(names(), isEmpty);
      expect(asked, ['all']);
      // What an earlier try left goes when the download is given up on.
      asked.clear();
      await expectLater(server.download('/files/stubborn', to: to), throwsA(isA<Offline>()));
      expect(names(), isNotEmpty);
      final cancel = Cancel();
      final Future<void> again = server.download('/files/slow', to: to, cancel: cancel);
      Object? failure;
      unawaited(again.then<void>((_) {}, onError: (Object error) => failure = error));
      await Future<void>.delayed(const Duration(milliseconds: 200));
      cancel();
      for (var i = 0; i < 100 && failure == null; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      expect(failure, isA<Cancelled>());
      expect(names(), isEmpty);
    });
  });

  group('with a stand-in server', () {
    test('a download saves what the route answers: bytes, text or JSON', () async {
      final sample = stub({
        'GET /bytes': (call) => const Reply(200, <int>[1, 2, 3]),
        'GET /text': (call) => const Reply(200, 'a,b\n1,2\n'),
        'GET /json': (call) => const Reply(200, {'ok': true}),
        'GET /gone': (call) => const Reply(404, {'message': 'Gone'}),
      });
      server.use(sample.answer);
      final progress = <double>[];
      await server.download('/bytes', to: '${folder.path}/a.bin', onProgress: progress.add);
      await server.download('/text', to: '${folder.path}/b.csv');
      await server.download('/json', to: '${folder.path}/c.json');
      expect(File('${folder.path}/a.bin').readAsBytesSync(), [1, 2, 3]);
      expect(File('${folder.path}/b.csv').readAsStringSync(), 'a,b\n1,2\n');
      expect(File('${folder.path}/c.json').readAsStringSync(), '{"ok":true}');
      expect(progress, [1]);
      await expectLater(server.download('/gone', to: '${folder.path}/d.bin'), throwsA(isA<ServerError>()));
      expect(names(), ['a.bin', 'b.csv', 'c.json']);
    });

    test('a route can read a file that was sent from the disk', () async {
      final File note = File('${folder.path}/note.txt')..writeAsStringSync('hello');
      String? got;
      String? named;
      final sample = stub({
        'POST /notes': (call) async {
          got = utf8.decode(await call.request.upload!.read());
          named = call.request.upload!.filename;
          return const Reply(201, {'ok': true});
        },
      });
      server.use(sample.answer);
      await server.upload<Object?>('/notes', Upload.file(note.path));
      expect(got, 'hello');
      expect(named, 'note.txt');
      expect(await const Upload([1, 2], filename: 'x').read(), [1, 2]);
    });
  });
}
