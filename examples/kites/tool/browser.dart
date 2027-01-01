// A browser to test with: Chrome without a window, driven over its
// debugging connection. Only what dart:io has, so that a test of the pages
// asks for no package and no Node.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Where Chrome is on this machine, or null. `CHROME` says, when it is set.
String? findChrome() {
  final String? named = Platform.environment['CHROME'];
  if (named != null && named.isNotEmpty) {
    return named;
  }
  for (final String name in <String>['google-chrome', 'chromium', 'chromium-browser', 'chrome']) {
    for (final String folder in (Platform.environment['PATH'] ?? '').split(Platform.isWindows ? ';' : ':')) {
      final File file = File('$folder${Platform.pathSeparator}$name');
      if (file.existsSync()) {
        return file.path;
      }
    }
  }
  const String mac = '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome';
  return File(mac).existsSync() ? mac : null;
}

/// One tab of a Chrome started for a test.
class Browser {
  Browser._(this._chrome, this._socket, this._profile);

  final Process _chrome;
  final WebSocket _socket;
  final Directory _profile;
  final Map<int, Completer<Map<String, Object?>>> _asked = <int, Completer<Map<String, Object?>>>{};
  int _next = 0;
  String? _session;

  /// What the page threw, and what it wrote to the console as an error.
  final List<String> errors = <String>[];

  /// Each request stopped on its way out: see [answer].
  final List<({String method, String url, String? body})> requests = <({String method, String url, String? body})>[];

  static Future<Browser> start(String chrome) async {
    final Directory profile = await Directory.systemTemp.createTemp('fl-browser');
    final Process process = await Process.start(chrome, <String>[
      '--headless=new',
      '--no-sandbox',
      '--disable-gpu',
      '--no-first-run',
      '--remote-debugging-port=0',
      '--user-data-dir=${profile.path}',
      'about:blank',
    ]);
    final Completer<String> address = Completer<String>();
    process.stderr.transform(utf8.decoder).transform(const LineSplitter()).listen((String line) {
      final Match? found = RegExp(r'DevTools listening on (ws://\S+)').firstMatch(line);
      if (found != null && !address.isCompleted) {
        address.complete(found.group(1)!);
      }
    });
    process.stdout.drain<void>();
    final WebSocket socket = await WebSocket.connect(
      await address.future.timeout(
        const Duration(seconds: 30),
        onTimeout: () => throw StateError('Chrome did not start.'),
      ),
    );
    final Browser browser = Browser._(process, socket, profile);
    socket.listen(browser._heard);
    final Map<String, Object?> target = await browser._ask('Target.createTarget', <String, Object?>{
      'url': 'about:blank',
    });
    final Map<String, Object?> attached = await browser._ask('Target.attachToTarget', <String, Object?>{
      'targetId': target['targetId'],
      'flatten': true,
    });
    browser._session = attached['sessionId']! as String;
    await browser._ask('Page.enable');
    await browser._ask('Runtime.enable');
    return browser;
  }

  void _heard(Object? data) {
    final Map<String, Object?> message = jsonDecode(data! as String) as Map<String, Object?>;
    final Object? id = message['id'];
    if (id is int) {
      final Completer<Map<String, Object?>>? waiting = _asked.remove(id);
      if (message['error'] != null) {
        waiting?.completeError(StateError('${message['error']}'));
      } else {
        waiting?.complete((message['result'] as Map<String, Object?>?) ?? <String, Object?>{});
      }
      return;
    }
    final Map<String, Object?> about = (message['params'] as Map<String, Object?>?) ?? <String, Object?>{};
    switch (message['method']) {
      case 'Runtime.exceptionThrown':
        final Map<String, Object?> details = about['exceptionDetails']! as Map<String, Object?>;
        errors.add('${(details['exception'] as Map<String, Object?>?)?['description'] ?? details['text']}');
      case 'Runtime.consoleAPICalled' when about['type'] == 'error':
        errors.add(
          (about['args']! as List<Object?>).map((Object? one) => (one! as Map<String, Object?>)['value']).join(' '),
        );
      case 'Fetch.requestPaused':
        final Map<String, Object?> request = about['request']! as Map<String, Object?>;
        requests.add((
          method: request['method']! as String,
          url: request['url']! as String,
          body: request['postData'] as String?,
        ));
        unawaited(
          _ask('Fetch.fulfillRequest', <String, Object?>{
            'requestId': about['requestId'],
            'responseCode': 200,
            'responseHeaders': <Map<String, String>>[
              <String, String>{'name': 'content-type', 'value': 'application/json'},
              <String, String>{'name': 'access-control-allow-origin', 'value': '*'},
              <String, String>{'name': 'access-control-allow-headers', 'value': '*'},
              <String, String>{'name': 'access-control-allow-methods', 'value': '*'},
            ],
            'body': base64Encode(utf8.encode(_answers(request['method']! as String, request['url']! as String))),
          }),
        );
    }
  }

  String Function(String method, String url) _answers = (_, _) => '{}';

  Future<Map<String, Object?>> _ask(String method, [Map<String, Object?> about = const <String, Object?>{}]) {
    final int id = _next++;
    final Completer<Map<String, Object?>> answer = Completer<Map<String, Object?>>();
    _asked[id] = answer;
    _socket.add(jsonEncode(<String, Object?>{'id': id, 'method': method, 'params': about, 'sessionId': ?_session}));
    return answer.future.timeout(
      const Duration(seconds: 30),
      onTimeout: () => throw StateError('$method had no answer.'),
    );
  }

  /// Stops every request to addresses like [pattern] (`*` for anything)
  /// before it leaves, notes it in [requests], and answers it with what
  /// [body] gives: a stand-in for a server the test does not have.
  Future<void> answer(String pattern, String Function(String method, String url) body) async {
    _answers = body;
    await _ask('Fetch.enable', <String, Object?>{
      'patterns': <Map<String, String>>[
        <String, String>{'urlPattern': pattern},
      ],
    });
  }

  /// Runs [script] in every page before anything of its own.
  Future<void> first(String script) =>
      _ask('Page.addScriptToEvaluateOnNewDocument', <String, Object?>{'source': script});

  /// The window's size, as a phone's or a desk's.
  Future<void> size(int width, int height) => _ask('Emulation.setDeviceMetricsOverride', <String, Object?>{
    'width': width,
    'height': height,
    'deviceScaleFactor': 1,
    'mobile': false,
  });

  /// What [script] comes to in the page.
  Future<Object?> eval(String script) async {
    final Map<String, Object?> answer = await _ask('Runtime.evaluate', <String, Object?>{
      'expression': script,
      'awaitPromise': true,
      'returnByValue': true,
    });
    if (answer['exceptionDetails'] != null) {
      throw StateError('$script\n${answer['exceptionDetails']}');
    }
    return (answer['result']! as Map<String, Object?>)['value'];
  }

  /// Waits until [script] is true in the page.
  Future<void> until(String script, {String? what}) async {
    final Stopwatch waited = Stopwatch()..start();
    while (waited.elapsed < const Duration(seconds: 10)) {
      try {
        if (await eval('!!($script)') == true) {
          return;
        }
      } on StateError {
        // Between two pages there is nothing to ask.
      }
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    throw StateError('Waited ten seconds for: ${what ?? script}');
  }

  /// Opens [url] and waits until the page's own script, if it has one, runs.
  Future<void> open(String url, {bool live = true}) async {
    await _ask('Page.navigate', <String, Object?>{'url': url});
    await until('document.readyState === "complete" && location.href !== "about:blank"', what: 'the page at $url');
    if (live) {
      await until('window.flTap', what: 'the page at $url to be live');
    }
  }

  /// Clicks what [selector] finds, as a pointer would, in the middle of it.
  Future<void> click(String selector) async {
    final Object? at = await eval(
      '(()=>{const e=document.querySelector(${jsonEncode(selector)});if(!e)return null;'
      'e.scrollIntoView({block:"center"});const r=e.getBoundingClientRect();return [r.x+r.width/2,r.y+r.height/2]})()',
    );
    if (at == null) {
      throw StateError('Nothing to click at: $selector');
    }
    final List<Object?> point = at as List<Object?>;
    for (final String type in <String>['mousePressed', 'mouseReleased']) {
      await _ask('Input.dispatchMouseEvent', <String, Object?>{
        'type': type,
        'x': point[0],
        'y': point[1],
        'button': 'left',
        'clickCount': 1,
      });
    }
  }

  /// Types [text] where the caret is, as a keyboard would.
  Future<void> type(String text) => _ask('Input.insertText', <String, Object?>{'text': text});

  /// Presses one key, by its name: `Enter`, `Tab`.
  Future<void> press(String key) async {
    final int code = switch (key) {
      'Enter' => 13,
      'Tab' => 9,
      _ => throw ArgumentError(key),
    };
    for (final String type in <String>['keyDown', 'keyUp']) {
      await _ask('Input.dispatchKeyEvent', <String, Object?>{
        'type': type,
        'key': key,
        'code': key,
        'windowsVirtualKeyCode': code,
        if (key == 'Enter' && type == 'keyDown') 'text': '\r',
      });
    }
  }

  Future<void> close() async {
    await _socket.close();
    _chrome.kill();
    await _chrome.exitCode;
    try {
      await _profile.delete(recursive: true);
    } on FileSystemException {
      // Chrome may still be letting go of it.
    }
  }
}

/// Serves the files of a written site from [folder], as a host would.
Future<HttpServer> serveFolder(String folder) async {
  final HttpServer server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  const Map<String, String> kinds = <String, String>{
    'html': 'text/html; charset=utf-8',
    'js': 'text/javascript',
    'mjs': 'text/javascript',
    'wasm': 'application/wasm',
    'json': 'application/json',
    'css': 'text/css',
    'xml': 'application/xml',
    'txt': 'text/plain; charset=utf-8',
  };
  server.listen((HttpRequest request) async {
    String path = request.uri.path;
    if (path.contains('..')) {
      request.response.statusCode = HttpStatus.forbidden;
      return request.response.close();
    }
    File file = File('$folder$path');
    if (!file.existsSync()) {
      file = File('$folder${path.endsWith('/') ? path : '$path/'}index.html');
      path = file.path;
    }
    if (!file.existsSync()) {
      request.response.statusCode = HttpStatus.notFound;
      return request.response.close();
    }
    request.response.headers.set('content-type', kinds[path.split('.').last] ?? 'application/octet-stream');
    await request.response.addStream(file.openRead());
    return request.response.close();
  });
  return server;
}
