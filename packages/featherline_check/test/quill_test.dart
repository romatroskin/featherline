import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:featherline_check/quill.dart';
import 'package:flutter_test/flutter_test.dart';

/// The Dart program beside the one running the tests.
String? findDart() {
  final String? flutter = Platform.environment['FLUTTER_ROOT'];
  final candidates = <String>[if (flutter != null) '$flutter/bin/cache/dart-sdk/bin/dart', Platform.resolvedExecutable];
  for (final String path in candidates) {
    if (File(path).existsSync() && path.split(Platform.pathSeparator).last.startsWith('dart')) {
      return path;
    }
  }
  return null;
}

/// The package list of the repository, found from the test's folder.
String? findPackages() {
  Directory folder = Directory.current;
  for (var i = 0; i < 5; i++) {
    final file = File('${folder.path}/.dart_tool/package_config.json');
    if (file.existsSync() && file.readAsStringSync().contains('"featherline"')) {
      return file.path;
    }
    folder = folder.parent;
  }
  return null;
}

void main() {
  test('the address flutter run prints becomes a web socket address', () {
    expect(serviceSocket('http://127.0.0.1:53211/AbCd=/'), 'ws://127.0.0.1:53211/AbCd=/ws');
    expect(serviceSocket('http://127.0.0.1:53211/AbCd='), 'ws://127.0.0.1:53211/AbCd=/ws');
    expect(serviceSocket('ws://127.0.0.1:53211/AbCd=/ws'), 'ws://127.0.0.1:53211/AbCd=/ws');
    expect(serviceSocket(' http://127.0.0.1:8181/\n'), 'ws://127.0.0.1:8181/ws');
  });

  test('the DevTools link flutter run prints leads to the same app', () {
    const String socket = 'ws://127.0.0.1:60704/EyhLNvzl-OI=/ws';
    // As the app serves DevTools itself, with the socket inside.
    expect(
      serviceSocket('http://127.0.0.1:60704/EyhLNvzl-OI=/devtools/?uri=ws://127.0.0.1:60704/EyhLNvzl-OI=/ws'),
      socket,
    );
    // The same link, with the address inside written as a browser does.
    expect(
      serviceSocket(
        'http://127.0.0.1:60704/EyhLNvzl-OI=/devtools/home?uri=ws%3A%2F%2F127.0.0.1%3A60704%2FEyhLNvzl-OI%3D%2Fws&compiler=wasm',
      ),
      socket,
    );
    // DevTools on a port of its own, given the service's address.
    expect(serviceSocket('http://127.0.0.1:9100?uri=http://127.0.0.1:60704/EyhLNvzl-OI=/'), socket);
    // With nothing inside it, the path still says where the app is.
    expect(serviceSocket('http://127.0.0.1:60704/EyhLNvzl-OI=/devtools/'), socket);
  });

  test('commands typed with + between them are split', () {
    expect(splitCommands(['tap', 'Save', '+', 'state', '+', 'set', 'count', '5']), [
      ['tap', 'Save'],
      ['state'],
      ['set', 'count', '5'],
    ]);
    expect(splitCommands(['state']), [
      ['state'],
    ]);
  });

  test('the report is one line of JSON', () {
    expect(quillReport(<String, Object?>{'calls': <Object?>[]}), 'FEATHERLINE_QUILL {"ok":true,"calls":[]}');
    expect(
      quillReport(<String, Object?>{'problem': 'No app'}, ok: false),
      'FEATHERLINE_QUILL {"ok":false,"problem":"No app"}',
    );
  });

  test('the tab is served from this computer only, and only its own files', () async {
    final folder = Directory(
      Directory('extension/devtools/build').existsSync()
          ? 'extension/devtools/build'
          : 'packages/featherline_check/extension/devtools/build',
    );
    final HttpServer server = await serveTab(folder, 'http://127.0.0.1:9/');
    addTearDown(() => server.close(force: true));
    expect(server.address.isLoopback, true);
    // The page is told to reach the app through this server.
    expect(tabAddress(server), 'http://127.0.0.1:${server.port}/?uri=ws%3A%2F%2F127.0.0.1%3A${server.port}%2Fws');

    final client = HttpClient();
    addTearDown(client.close);
    Future<(int, String?, String)> get(String path) async {
      final HttpClientResponse answer = await (await client.get('127.0.0.1', server.port, path)).close();
      return (answer.statusCode, answer.headers.contentType?.mimeType, await utf8.decodeStream(answer));
    }

    final (int status, String? kind, String page) = await get('/');
    expect(status, 200);
    expect(kind, 'text/html');
    expect(page, contains('<title>Quill</title>'));
    expect((await get('/quill_client.js')).$2, 'text/javascript');
    expect((await get('/quill.css')).$1, 200);
    // Nothing outside the folder, and nothing that is not a page, script or style.
    expect((await get('/../../pubspec.yaml')).$1, 404);
    expect((await get('/%2e%2e/config.yaml')).$1, 404);
    expect((await get('/nothing.js')).$1, 404);
  });

  test('with no app running, the problem says how to start one', () async {
    await expectLater(
      Quill.connect('http://127.0.0.1:9/'),
      throwsA(isA<QuillProblem>().having((QuillProblem p) => p.message, 'message', contains('flutter run'))),
    );
  });

  group('against a running program', () {
    final String? dart = findDart();
    final String? packages = findPackages();
    final String fixture = File('test/fixtures/quill_app.dart').existsSync()
        ? 'test/fixtures/quill_app.dart'
        : 'packages/featherline_check/test/fixtures/quill_app.dart';
    Process? program;
    late Quill quill;
    var address = '';

    setUpAll(() async {
      if (dart == null || packages == null) {
        return;
      }
      // Debug checks on, as in a Flutter debug build: the call log needs them.
      final Process started = program = await Process.start(dart, <String>[
        '--enable-asserts',
        '--enable-vm-service=0',
        '--disable-service-auth-codes',
        '--packages=$packages',
        fixture,
      ]);
      final found = Completer<String>();
      started.stdout.transform(utf8.decoder).transform(const LineSplitter()).listen((String line) {
        final Match? match = RegExp(r'listening on (http://\S+)').firstMatch(line);
        if (match != null && !found.isCompleted) {
          found.complete(match.group(1));
        }
      });
      started.stderr.transform(utf8.decoder).listen((_) {});
      address = await found.future.timeout(const Duration(seconds: 60));
      quill = await Quill.connect(address);
      // Let the program read its state and get its first answers.
      await Future<void>.delayed(const Duration(seconds: 1));
    });

    tearDownAll(() async {
      if (program != null) {
        await quill.close();
        program!.kill();
      }
    });

    final Object? skip = dart == null || packages == null
        ? 'No Dart program or package list found to start one.'
        : null;

    Map<String, Object?> thing(Map<String, Object?> answer, String name) =>
        (answer['state']! as Map<String, Object?>)[name]! as Map<String, Object?>;

    test('state lists what the program declares, by name, with values', () async {
      final Map<String, Object?> answer = await quill.state();
      expect(thing(answer, 'count'), containsPair('value', 2));
      expect(thing(answer, 'count'), containsPair('kind', 'state'));
      expect(thing(answer, 'period'), containsPair('value', 'week'));
      expect(thing(answer, 'doubled'), containsPair('kind', 'computed'));
      expect(thing(answer, 'roasts'), containsPair('status', 'ready'));
      expect((thing(answer, 'roasts')['data']! as List<Object?>).length, 2);
      expect(thing(answer, 'broken'), containsPair('status', 'failed'));
      expect(thing(answer, 'server'), containsPair('base', 'https://example.test'));
      // Dart makes a top-level value when it is first read. This one never
      // was, so Quill reads it.
      expect(thing(answer, 'neverRead'), containsPair('value', 'untouched'));
      // What is not state is not listed, read or not.
      expect(answer['state'], isNot(contains('plainList')));
      expect(answer['state'], isNot(contains('motto')));
      expect(answer.containsKey('notReadYet'), false);
    }, skip: skip);

    test('state inside an object of the program\'s own is listed as object.field', () async {
      final Map<String, Object?> answer = await quill.state();
      expect(thing(answer, 'filters.query'), containsPair('value', 'heron'));
      expect(thing(answer, 'filters.onlyDark'), containsPair('value', false));
      expect(thing(await quill.state(only: 'filters.query'), 'filters.query'), containsPair('kind', 'state'));
      final Map<String, Object?> changed = await quill.set('filters.onlyDark', 'true');
      expect(thing(changed, 'filters.onlyDark'), containsPair('value', true));
    }, skip: skip);

    test('state in a map behind a getter, and in objects in a list, is found', () async {
      final Map<String, Object?> answer = await quill.state();
      expect(thing(answer, 'board.counts[open]'), containsPair('value', 3));
      expect(thing(answer, 'board.counts[closed]'), containsPair('value', 1));
      expect(thing(answer, 'board.tabs[0].query'), containsPair('value', 'heron'));
      final Map<String, Object?> changed = await quill.set('board.counts[open]', '9');
      expect(thing(changed, 'board.counts[open]'), containsPair('value', 9));
    }, skip: skip);

    test('files changed after the app loaded its code are named, older ones are not', () async {
      final Directory folder = Directory.systemTemp.createTempSync('quill');
      addTearDown(() => folder.deleteSync(recursive: true));
      Directory('${folder.path}/lib/feature').createSync(recursive: true);
      File('${folder.path}/lib/feature/new.dart').writeAsStringSync('// edited after the app started');
      File('${folder.path}/lib/old.dart')
        ..writeAsStringSync('// as the app has it')
        ..setLastModifiedSync(DateTime.now().subtract(const Duration(hours: 1)));
      File('${folder.path}/lib/notes.txt').writeAsStringSync('not code');
      // The program started a moment ago; let the second of grace pass.
      await Future<void>.delayed(const Duration(milliseconds: 1200));
      File('${folder.path}/lib/feature/new.dart').writeAsStringSync('// edited again');
      final List<String> changed = await quill.changedSinceLoaded(folder: folder.path);
      expect(changed, ['lib/feature/new.dart']);
      expect(
        quillReport(<String, Object?>{'state': 1}, changed: changed),
        contains('"warning":"The app is running older code'),
      );
      expect(quillReport(<String, Object?>{'state': 1}), isNot(contains('warning')));
    }, skip: skip);

    test('secrets and private-looking state are not printed', () async {
      final Map<String, Object?> answer = await quill.state();
      expect(thing(answer, 'session'), {'kind': 'secret', 'key': 'token', 'set': true, 'in': isNotNull});
      expect(thing(answer, 'tokenField'), containsPair('value', '(hidden)'));
      final String everything = quillReport(answer);
      expect(everything, isNot(contains('ghp_do_not_print_me')));
      expect(everything, isNot(contains('typed-but-private')));
    }, skip: skip);

    test('a value of the program\'s own type is written through its shape', () async {
      expect(thing(await quill.state(only: 'favourite'), 'favourite')['value'], {'name': 'Kestrel', 'kilos': 22});
    }, skip: skip);

    test('set changes a value, and what follows from it changes too', () async {
      await quill.set('count', '5');
      expect(thing(await quill.state(only: 'doubled'), 'doubled'), containsPair('value', 10));
      final Map<String, Object?> answer = await quill.set('period', 'Period.month');
      expect(thing(answer, 'period'), containsPair('value', 'month'));
    }, skip: skip);

    test('a value of the wrong type is refused with the compiler\'s reason', () async {
      await expectLater(
        quill.set('count', "'x'"),
        throwsA(isA<QuillProblem>().having((QuillProblem p) => p.message, 'message', contains("can't be assigned"))),
      );
    }, skip: skip);

    test('calls lists what was sent, with status or error', () async {
      await quill.reload('roasts');
      final calls = (await quill.calls())! as List<Object?>;
      final Iterable<Map<String, Object?>> sent = calls.cast<Map<String, Object?>>();
      expect(sent.where((c) => c['url'] == 'https://example.test/roasts' && c['status'] == 200).length, 2);
      expect(sent.where((c) => c['url'] == 'https://example.test/missing' && c['error'] != null).length, 1);
    }, skip: skip);

    test('run evaluates Dart in the program', () async {
      await quill.set('count', '7');
      expect(await quill.run('count() + 100'), '107');
    }, skip: skip);

    test('the client of the DevTools tab reads and changes the same program', () async {
      final ProcessResult node;
      try {
        node = await Process.run('node', <String>['--version']);
      } on ProcessException {
        markTestSkipped('Node is not installed here.');
        return;
      }
      if (node.exitCode != 0 || !RegExp(r'^v(2[2-9]|[3-9]\d)').hasMatch('${node.stdout}')) {
        markTestSkipped('Node 22 or later is needed, for its web socket.');
        return;
      }
      final String script = File('test/quill_tab_test.mjs').existsSync()
          ? 'test/quill_tab_test.mjs'
          : 'packages/featherline_check/test/quill_tab_test.mjs';
      final ProcessResult run = await Process.run('node', <String>[script, address]);
      expect('${run.stdout}${run.stderr}', contains('QUILL_TAB_OK'));
      expect(run.exitCode, 0);
    }, skip: skip);

    test('the tab\'s server passes a page\'s connection on to the program', () async {
      final folder = Directory(
        Directory('extension/devtools/build').existsSync()
            ? 'extension/devtools/build'
            : 'packages/featherline_check/extension/devtools/build',
      );
      final HttpServer server = await serveTab(folder, address);
      addTearDown(() => server.close(force: true));
      // Quill itself, through the server, as the page would be.
      final Quill through = await Quill.connect('ws://127.0.0.1:${server.port}/ws');
      addTearDown(through.close);
      expect(thing(await through.state(only: 'doubled'), 'doubled'), containsPair('kind', 'computed'));

      // A page from somewhere else is turned away.
      final client = HttpClient();
      addTearDown(client.close);
      final HttpClientRequest foreign = await client.get('127.0.0.1', server.port, '/ws');
      foreign.headers
        ..set('connection', 'Upgrade')
        ..set('upgrade', 'websocket')
        ..set('sec-websocket-version', '13')
        ..set('sec-websocket-key', 'dGhlIHNhbXBsZSBub25jZQ==')
        ..set('origin', 'https://example.com');
      expect((await foreign.close()).statusCode, 403);
    }, skip: skip);

    test('a name the program does not declare is a clear problem', () async {
      await expectLater(quill.state(only: 'nothing'), throwsA(isA<QuillProblem>()));
      await expectLater(quill.set('nothing', '1'), throwsA(isA<QuillProblem>()));
    }, skip: skip);

    test('a command without what it needs says so', () async {
      await expectLater(runQuill(quill, <String>['tap']), throwsA(isA<QuillProblem>()));
      await expectLater(runQuill(quill, <String>['scroll']), throwsA(isA<QuillProblem>()));
      await expectLater(
        runQuill(quill, <String>['look', 'pink']),
        throwsA(
          isA<QuillProblem>().having((QuillProblem p) => p.message, 'message', contains('dark, light or system')),
        ),
      );
      await expectLater(runQuill(quill, <String>['bogus']), throwsA(isA<QuillProblem>()));
    }, skip: skip);
  });
}
