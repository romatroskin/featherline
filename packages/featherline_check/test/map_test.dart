// Pure Dart: no Flutter is needed to run these.
import 'dart:io';

import 'package:featherline_check/map.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory app;

  void write(String path, String text) {
    final File file = File('${app.path}/$path');
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(text);
  }

  setUp(() {
    app = Directory.systemTemp.createTempSync('map');
    write('lib/todos/todos.dart', '''
final token = secret('token');
final session = scope('session', token.call);
final query = state('');
final todos = session.paged<Todo>((c) => server.page('/todos?per_page=30', c, shape: todoShape));
final _setDone = session.queued('setDone', (d) => server.put('/todos/\${d.id}/done'));
final sample = stub({'GET /todos': (call) => [], 'PUT /todos/:id/done': (call) => const Reply(204)});
// final old = state(0);
''');
    write('lib/todos/todos_screens.dart', '''
final home = screen('/', homeView, examples: [example('loaded', []), example('empty', [])]);
final detail = screenOf<int>('/todos/:id', detailView, requires: signedIn,
  examples: [example('open', [], 1)]);
final bare = screen('/bare', () => Page([]));
Widget detailView(int id) {
  final note = keep('note', () => state(''));
  return Page([]);
}
''');
  });
  tearDown(() => app.deleteSync(recursive: true));

  test('screens with their paths, views, examples and guards', () {
    final AppMap map = mapApp(app.path);
    expect(
      map.screens.map((MappedScreen s) => '${s.name} ${s.path} ${s.view} ${s.examples} ${s.guard} ${s.line}'),
      <String>[
        'home / homeView [loaded, empty] null 1',
        'detail /todos/:id detailView [open] signedIn 2',
        'bare /bare null [] null 4',
      ],
    );
  });

  test('state with how long each piece lives', () {
    final AppMap map = mapApp(app.path);
    expect(map.state.map((MappedState s) => '${s.name} ${s.kind} ${s.lives}'), <String>[
      'token secret app',
      'session scope app',
      'query state app',
      'todos paged session',
      '_setDone queued session',
      'note state screen',
    ]);
  });

  test('server calls and the routes of the stand-in', () {
    final AppMap map = mapApp(app.path);
    expect(map.calls.map((MappedCall c) => '${c.method} ${c.path} ${c.line}'), <String>[
      'GET /todos 4',
      r'PUT /todos/${d.id}/done 5',
    ]);
    expect(map.standIn, <String>['GET /todos', 'PUT /todos/:id/done']);
  });

  test('the text names every part, and the report is one line of JSON', () {
    final AppMap map = mapApp(app.path);
    final String text = describeMap(map);
    expect(text, contains('2 files, 15 lines.'));
    expect(text, contains('lives while session is open'));
    expect(text, contains('(inline)'));
    expect(text, contains('no examples'));
    expect(mapReport(map), startsWith('FEATHERLINE_MAP {"screens":[{"name":"home","path":"/","view":"homeView"'));
    expect(mapReport(map).contains('\n'), false);
  });
}
