/// Reads a Featherline app's code and gives a map of it: its screens with
/// their paths and examples, what state it declares and how long each
/// piece lives, and which server routes it calls.
///
/// From the app's folder:
///
/// ```sh
/// dart run featherline_check:map
/// ```
///
/// It is what someone, or an agent, new to the app reads first instead of
/// opening every file. It reads the text of the code and changes nothing.
library;

import 'dart:convert';
import 'dart:io';

/// One screen of the app.
class MappedScreen {
  /// A screen as found in the code.
  const MappedScreen(this.name, this.path, this.view, this.examples, this.guard, this.file, this.line);

  /// The name of the variable holding the screen.
  final String name;

  /// The path as written, such as `/todos/:id`.
  final String path;

  /// The function that builds it, or null when it is written inline.
  final String? view;

  /// The names of its examples.
  final List<String> examples;

  /// The guard it requires, if any.
  final String? guard;

  /// The file it is declared in, relative to the app.
  final String file;

  /// The line it is declared on.
  final int line;

  /// This screen as JSON, as it appears in the report line.
  Map<String, Object?> toJson() => <String, Object?>{
    'name': name,
    'path': path,
    'view': view,
    'examples': examples,
    'requires': guard,
    'file': file,
    'line': line,
  };
}

/// One declared piece of state, or something else the logic is made of.
class MappedState {
  /// A piece of state as found in the code.
  const MappedState(this.name, this.kind, this.lives, this.file, this.line);

  /// The name of the variable, or the name given to `keep`.
  final String name;

  /// `state`, `computed`, `resource`, `paged`, `queued`, `stored`, `secret`,
  /// `field`, `form` or `scope`.
  final String kind;

  /// `app`, the name of the scope it is made through, or `screen` for what
  /// is kept for one visit.
  final String lives;

  /// The file it is declared in, relative to the app.
  final String file;

  /// The line it is declared on.
  final int line;

  /// This piece of state as JSON, as it appears in the report line.
  Map<String, Object?> toJson() => <String, Object?>{
    'name': name,
    'kind': kind,
    'lives': lives,
    'file': file,
    'line': line,
  };
}

/// One call to the server.
class MappedCall {
  /// A call to the server as found in the code.
  const MappedCall(this.method, this.path, this.file, this.line);

  /// The HTTP method, such as `GET`.
  final String method;

  /// The path as written, without its query.
  final String path;

  /// The file the call is in, relative to the app.
  final String file;

  /// The line the call is on.
  final int line;

  /// This call as JSON, as it appears in the report line.
  Map<String, Object?> toJson() => <String, Object?>{'method': method, 'path': path, 'file': file, 'line': line};
}

/// The map of an app.
class AppMap {
  /// A map made of what was found.
  const AppMap(this.screens, this.state, this.calls, this.standIn, this.files);

  /// Every screen, in the order of files and lines.
  final List<MappedScreen> screens;

  /// Every declared piece of state.
  final List<MappedState> state;

  /// Every call to the server.
  final List<MappedCall> calls;

  /// The routes the stand-in server answers.
  final List<String> standIn;

  /// Every file of the app with its number of lines.
  final Map<String, int> files;

  /// The map as JSON, as it appears in the report line.
  Map<String, Object?> toJson() => <String, Object?>{
    'screens': <Object?>[for (final MappedScreen s in screens) s.toJson()],
    'state': <Object?>[for (final MappedState s in state) s.toJson()],
    'calls': <Object?>[for (final MappedCall c in calls) c.toJson()],
    'standIn': standIn,
    'files': files,
  };
}

String _withoutComments(String text) => text
    .split('\n')
    .map((String line) {
      String? quote;
      for (int i = 0; i < line.length; i++) {
        final String c = line[i];
        if (quote != null) {
          if (c == r'\') {
            i++;
          } else if (c == quote) {
            quote = null;
          }
        } else if (c == "'" || c == '"') {
          quote = c;
        } else if (c == '/' && i + 1 < line.length && line[i + 1] == '/') {
          return line.substring(0, i);
        }
      }
      return line;
    })
    .join('\n');

String _call(String code, int open) {
  int depth = 0;
  String? quote;
  for (int i = open; i < code.length; i++) {
    final String c = code[i];
    if (quote != null) {
      if (c == r'\') {
        i++;
      } else if (c == quote) {
        quote = null;
      }
      continue;
    }
    if (c == "'" || c == '"') {
      quote = c;
    } else if (c == '(' || c == '[' || c == '{') {
      depth++;
    } else if (c == ')' || c == ']' || c == '}') {
      depth--;
      if (depth == 0) {
        return code.substring(open, i + 1);
      }
    }
  }
  return code.substring(open);
}

final RegExp _screenMade = RegExp(r'\bfinal\s+(?:[\w<>?, ]+\s+)?(\w+)\s*=\s*(?:screen|screenOf)\s*(?:<[^(]*>)?\s*\(');
final RegExp _declared = RegExp(
  r'\bfinal\s+(?:[\w<>?, ]+\s+)?(\w+)\s*=\s*(?:(\w+)\.)?(state|computed|resource|paged|queued|stored|secret|field|form|scope)\s*(?:<[^(]*>)?\(',
);
final RegExp _kept = RegExp(r'''\bkeep\s*(?:<[^(]*>)?\(\s*['"]([^'"]+)['"]\s*,\s*\(\)\s*=>\s*(?:\w+\.)?(\w+)''');
final RegExp _clientCall = RegExp(r'''\.(get|post|put|patch|delete|page)\s*(?:<[^(]*>)?\(\s*'(/[^']*)''');
final RegExp _stubRoute = RegExp(r"'((?:GET|POST|PUT|PATCH|DELETE) /[^']*)'");

/// Reads the app in [folder].
AppMap mapApp(String folder) {
  final Directory lib = Directory('$folder/lib');
  final List<File> files = <File>[
    if (lib.existsSync())
      for (final FileSystemEntity entity in lib.listSync(recursive: true))
        if (entity is File && entity.path.endsWith('.dart') && !entity.path.endsWith('.g.dart')) entity,
  ]..sort((File a, File b) => a.path.compareTo(b.path));

  final List<MappedScreen> screens = <MappedScreen>[];
  final List<MappedState> state = <MappedState>[];
  final List<MappedCall> calls = <MappedCall>[];
  final List<String> standIn = <String>[];
  final Map<String, int> sizes = <String, int>{};

  for (final File file in files) {
    final String path = file.path.substring(folder.length + 1).replaceAll(r'\', '/');
    final String text = file.readAsStringSync();
    final String code = _withoutComments(text);
    sizes[path] = '\n'.allMatches(text).length + (text.endsWith('\n') || text.isEmpty ? 0 : 1);
    int lineAt(int offset) => '\n'.allMatches(code.substring(0, offset)).length + 1;

    for (final RegExpMatch made in _screenMade.allMatches(code)) {
      final String call = _call(code, made.end - 1);
      final RegExpMatch? head = RegExp(r'''^\(\s*['"]([^'"]*)['"]\s*,\s*(\w+)?''').firstMatch(call);
      screens.add(
        MappedScreen(
          made.group(1)!,
          head?.group(1) ?? '',
          head?.group(2),
          <String>[
            for (final RegExpMatch e in RegExp(r'''\bexample\(\s*['"]([^'"]+)['"]''').allMatches(call)) e.group(1)!,
          ],
          RegExp(r'\brequires\s*:\s*(\w+)').firstMatch(call)?.group(1),
          path,
          lineAt(made.start),
        ),
      );
    }
    for (final RegExpMatch made in _declared.allMatches(code)) {
      state.add(MappedState(made.group(1)!, made.group(3)!, made.group(2) ?? 'app', path, lineAt(made.start)));
    }
    for (final RegExpMatch made in _kept.allMatches(code)) {
      state.add(MappedState(made.group(1)!, made.group(2)!, 'screen', path, lineAt(made.start)));
    }
    for (final RegExpMatch made in _clientCall.allMatches(code)) {
      final String verb = made.group(1)!;
      calls.add(
        MappedCall(
          verb == 'page' ? 'GET' : verb.toUpperCase(),
          made.group(2)!.split('?').first,
          path,
          lineAt(made.start),
        ),
      );
    }
    if (RegExp(r'\bstub\s*\(').hasMatch(code)) {
      standIn.addAll(_stubRoute.allMatches(code).map((RegExpMatch m) => m.group(1)!));
    }
  }
  return AppMap(screens, state, calls, standIn, sizes);
}

/// The map as text for a person.
String describeMap(AppMap map) {
  final StringBuffer out = StringBuffer();
  final int lines = map.files.values.fold(0, (int a, int b) => a + b);
  out.writeln('${map.files.length} files, $lines lines.\n');

  out.writeln('Screens (${map.screens.length})');
  for (final MappedScreen screen in map.screens) {
    out.writeln(
      '  ${screen.path.padRight(28)} ${screen.name} -> ${screen.view ?? '(inline)'}'
      '${screen.guard == null ? '' : '  requires ${screen.guard}'}  ${screen.file}:${screen.line}',
    );
    out.writeln(
      '  ${''.padRight(28)} ${screen.examples.isEmpty ? 'no examples' : 'examples: ${screen.examples.join(', ')}'}',
    );
  }

  final List<String> lifetimes = <String>[
    'app',
    ...<String>{for (final MappedState s in map.state) s.lives}.where((String l) => l != 'app' && l != 'screen'),
    'screen',
  ];
  out.writeln('\nState (${map.state.length})');
  for (final String lifetime in lifetimes) {
    final List<MappedState> these = map.state.where((MappedState s) => s.lives == lifetime).toList();
    if (these.isEmpty) {
      continue;
    }
    out.writeln(switch (lifetime) {
      'app' => '  lives as long as the app',
      'screen' => '  lives for one visit of a screen',
      _ => '  lives while $lifetime is open',
    });
    for (final MappedState s in these) {
      out.writeln('    ${s.name.padRight(22)} ${s.kind.padRight(9)} ${s.file}:${s.line}');
    }
  }

  out.writeln('\nServer calls (${map.calls.length})');
  for (final MappedCall call in map.calls) {
    out.writeln('  ${call.method.padRight(6)} ${call.path.padRight(40)} ${call.file}:${call.line}');
  }
  if (map.standIn.isNotEmpty) {
    out.writeln('\nThe stand-in answers ${map.standIn.length} routes.');
  }
  return out.toString();
}

/// The map as one line for a tool or an agent.
String mapReport(AppMap map) => 'FEATHERLINE_MAP ${jsonEncode(map.toJson())}';
