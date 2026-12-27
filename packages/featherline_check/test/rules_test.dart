// Pure Dart: no Flutter is needed to run these.
import 'dart:io';

import 'package:featherline_check/rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory app;

  void write(String path, String text) {
    final File file = File('${app.path}/$path');
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(text);
  }

  List<String> rules() => checkRules(app.path).map((Finding f) => '${f.rule} ${f.file}:${f.line}').toList();

  setUp(() => app = Directory.systemTemp.createTempSync('rules'));
  tearDown(() => app.deleteSync(recursive: true));

  const String goodMain = '''
import 'package:featherline/featherline.dart';
final List<Screen> allScreens = [homeScreen];
''';

  test('an app that keeps the rules has no findings', () {
    write('lib/main.dart', goodMain);
    write('lib/todos/todos.dart', '''
import 'package:featherline/core.dart';
final server = api('https://example.com'); // see https://example.com/docs
final todos = session.paged((c) => server.page('/todos', c, shape: todoShape));
final _setDone = session.queued<Done>('setDone', (d) => server.put('/todos/\${d.id}/done'), shape: doneShape);
final sample = stub({'GET /todos': (call) => [], 'PUT /todos/:id/done': (call) => const Reply(204)});
''');
    write('lib/todos/todos_screens.dart', '''
import 'package:featherline/featherline.dart';
final homeScreen = screen('/', homeView, examples: [example('loaded', [])]);
Widget homeView() => Page(title: texts().todos, [Text(texts().hello), Text('\$count'), Text('-')]);
''');
    expect(rules(), isEmpty);
  });

  test('a screen written inline, without examples and missing from the list', () {
    write('lib/main.dart', goodMain);
    write('lib/a_screens.dart', '''
final homeScreen = screen('/', homeView, examples: [example('loaded', [])]);
final other = screen('/other', () => Page([]));
final detail = screenOf<int>('/d/:id', detailView,
  examples: [example('one', [], 1)]);
''');
    expect(rules(), <String>[
      'inline-screen lib/a_screens.dart:2',
      'no-examples lib/a_screens.dart:2',
      'screen-not-listed lib/a_screens.dart:2',
      'screen-not-listed lib/a_screens.dart:3',
    ]);
  });

  test('text, colours and paddings written in a screen', () {
    write('lib/a_screens.dart', '''
Widget view() => Page(title: 'My todos', [
  Text('Nothing here yet'),
  Button(texts().add, onTap: add),
  Box(color: Color(0xFF112233), padding: EdgeInsets.all(8)),
  // Text('in a comment')
]);
''');
    expect(rules(), <String>[
      'text-in-screen lib/a_screens.dart:1',
      'text-in-screen lib/a_screens.dart:2',
      'literal-style lib/a_screens.dart:4',
    ]);
  });

  test('state managed by hand, a raw client and JSON by hand', () {
    write('lib/logic.dart', '''
import 'package:http/http.dart' as http;
final controller = TextEditingController();
class Todo {
  factory Todo.fromJson(Map<String, dynamic> json) => Todo();
}
void f() { setState(() {}); }
''');
    expect(rules(), <String>[
      'raw-http lib/logic.dart:1',
      'managed-state lib/logic.dart:2',
      'hand-json lib/logic.dart:4',
      'managed-state lib/logic.dart:6',
    ]);
  });

  test('a logic file that imports widgets, and Material anywhere', () {
    write('lib/logic.dart', '''
import 'package:featherline/core.dart';
import 'package:featherline/featherline.dart';
final count = state(0);
''');
    write('lib/x_screens.dart', "import 'package:flutter/material.dart';\n");
    expect(rules(), <String>['logic-imports-ui lib/logic.dart:2', 'material-import lib/x_screens.dart:1']);
  });

  test('a server call the stand-in cannot answer, and a write that is not queued', () {
    write('lib/client.dart', '''
final sample = stub({'GET /repos/:owner/:name': (call) => {}});
Future<Repo> repo(String path) => server.get('/repos/\$path', shape: repoShape);
Future<void> star(String path) => server.put('/user/starred/\$path');
''');
    expect(rules(), <String>['route-without-stand-in lib/client.dart:3', 'write-not-queued lib/client.dart:3']);
  });

  test('a finding that is meant can be allowed, on its line or the one above', () {
    write('lib/a_screens.dart', '''
Widget view() => Page([
  Text('OK'), // featherline: allow text-in-screen
  // featherline: allow literal-style
  Box(color: Color(0xFF112233)),
  Text('Not allowed'),
]);
''');
    expect(rules(), <String>['text-in-screen lib/a_screens.dart:5']);
  });

  test('the report is one line of JSON', () {
    write('lib/a_screens.dart', "Widget view() => Text('Hello there');\n");
    final String line = rulesReport(checkRules(app.path));
    expect(
      line,
      startsWith(
        'FEATHERLINE_RULES {"ok":false,"findings":[{"rule":"text-in-screen","file":"lib/a_screens.dart","line":1,',
      ),
    );
    expect(rulesReport(const <Finding>[]), 'FEATHERLINE_RULES {"ok":true,"findings":[]}');
  });
}
