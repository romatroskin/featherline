/// Reads a Featherline app's code and reports where it breaks the rules of
/// the agent guide: text written in a screen, a screen with no examples or
/// missing from the list of all screens, state managed by hand, a raw HTTP
/// client, JSON code written by hand, literal colours and paddings, a
/// server route the stand-in cannot answer.
///
/// From the app's folder:
///
/// ```sh
/// dart run featherline_check:rules
/// ```
///
/// It reads the text of the code and changes nothing. A finding names the
/// rule, the file and the line. Where a finding is wrong, or the code is
/// meant, put `// featherline: allow <rule>` on that line or the one above.
library;

import 'dart:convert';
import 'dart:io';

/// One place where the code breaks a rule.
class Finding {
  /// A finding of [rule] at [line] of [file], with a [message].
  const Finding(this.rule, this.file, this.line, this.message);

  /// The rule's short name, as used in `// featherline: allow <rule>`.
  final String rule;

  /// The file, relative to the app's folder.
  final String file;

  /// The line, counted from 1.
  final int line;

  /// What is wrong and what to write instead.
  final String message;

  /// This finding as JSON, as it appears in the report line.
  Map<String, Object?> toJson() => <String, Object?>{'rule': rule, 'file': file, 'line': line, 'message': message};

  @override
  String toString() => '$file:$line  $rule\n    $message';
}

/// Every rule's short name and what it asks for.
const Map<String, String> ruleNames = <String, String>{
  'material-import': 'Material and Cupertino are not imported.',
  'logic-imports-ui': 'A logic file imports package:featherline/core.dart only.',
  'inline-screen': 'A screen\'s body is a named function.',
  'no-examples': 'Every screen has examples.',
  'screen-not-listed': 'Every screen is in the list of all screens.',
  'text-in-screen': 'Texts the user reads are in texts.dart.',
  'managed-state': 'State is declared, not managed: no setState, no controllers.',
  'raw-http': 'Server calls go through the app\'s api.',
  'hand-json': 'Types cross the wire through a shape.',
  'literal-style': 'Colours, spacing and type come from tokens.',
  'write-not-queued': 'A write the user makes is queued.',
  'route-without-stand-in': 'Every server route has an answer in the stand-in.',
};

class _Source {
  _Source(this.path, String text) : raw = text.split('\n'), code = _withoutComments(text);

  final String path;
  final List<String> raw;

  /// The text with comments blanked out, line for line.
  final String code;

  late final List<int> _starts = <int>[
    0,
    for (int i = 0; i < code.length; i++)
      if (code.codeUnitAt(i) == 10) i + 1,
  ];

  int lineAt(int offset) {
    int low = 0, high = _starts.length - 1;
    while (low < high) {
      final int middle = (low + high + 1) ~/ 2;
      if (_starts[middle] <= offset) {
        low = middle;
      } else {
        high = middle - 1;
      }
    }
    return low + 1;
  }

  bool allows(String rule, int line) {
    bool says(int n) =>
        n >= 1 && n <= raw.length && RegExp('featherline:\\s*allow\\b.*\\b$rule\\b').hasMatch(raw[n - 1]);
    return says(line) || says(line - 1);
  }

  bool get isScreens => path.endsWith('_screens.dart') || path.endsWith('_screen.dart');
}

/// Blanks `//` comments, keeping every line break, so offsets still give
/// the right line. A `//` inside a string (an address) is kept.
String _withoutComments(String text) {
  final StringBuffer out = StringBuffer();
  for (final String line in text.split('\n')) {
    String? quote;
    int cut = line.length;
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
        cut = i;
        break;
      }
    }
    out
      ..write(line.substring(0, cut))
      ..write('\n');
  }
  return out.toString();
}

/// The text from [open], the offset of a `(`, to the `)` that closes it.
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

final RegExp _screenMade = RegExp(r'\bfinal\s+(?:[\w<>?, ]+\s+)?(\w+)\s*=\s*(screen|screenOf)\s*(?:<[^(]*>)?\s*\(');
final RegExp _clientCall = RegExp(
  r'''\.(get|post|put|patch|delete|page|send)\s*(?:<[^(]*>)?\(\s*(?:'(GET|POST|PUT|PATCH|DELETE)'\s*,\s*)?'(/[^']*)''',
);
final RegExp _stubRoute = RegExp(r"'(GET|POST|PUT|PATCH|DELETE) (/[^']*)'");

List<String> _parts(String path) => path.split('?').first.split('/').where((String p) => p.isNotEmpty).toList();

/// Whether the stand-in's [route] can answer a call to [called]. A part of
/// the called path that is filled in at run time may stand for several
/// parts, since a value such as `owner/name` holds a slash.
bool _answers(List<String> route, List<String> called) {
  if (called.isEmpty) {
    return route.isEmpty;
  }
  if (route.isEmpty) {
    return false;
  }
  final String part = called.first;
  if (part.contains(r'$')) {
    for (int take = 1; take <= route.length; take++) {
      if (_answers(route.sublist(take), called.sublist(1))) {
        return true;
      }
    }
    return false;
  }
  return (route.first.startsWith(':') || route.first == part) && _answers(route.sublist(1), called.sublist(1));
}

/// Reads the app in [folder] and gives every place a rule is broken, in
/// the order of files and lines.
List<Finding> checkRules(String folder) {
  final Directory lib = Directory('$folder/lib');
  if (!lib.existsSync()) {
    return const <Finding>[];
  }
  final List<_Source> sources = <_Source>[
    for (final FileSystemEntity entity in lib.listSync(recursive: true))
      if (entity is File && entity.path.endsWith('.dart') && !entity.path.endsWith('.g.dart'))
        _Source(entity.path.substring(folder.length + 1).replaceAll(r'\', '/'), entity.readAsStringSync()),
  ]..sort((_Source a, _Source b) => a.path.compareTo(b.path));

  final List<Finding> found = <Finding>[];
  void report(_Source source, int offset, String rule, String message) {
    final int line = source.lineAt(offset);
    // One finding per rule and line is enough to send someone there.
    final bool said = found.any((Finding f) => f.rule == rule && f.file == source.path && f.line == line);
    if (!said && !source.allows(rule, line)) {
      found.add(Finding(rule, source.path, line, message));
    }
  }

  void each(_Source source, RegExp pattern, String rule, String Function(RegExpMatch match) message) {
    for (final RegExpMatch match in pattern.allMatches(source.code)) {
      report(source, match.start, rule, message(match));
    }
  }

  // What is known across files.
  final String everything = sources.map((_Source s) => s.code).join('\n');
  final RegExpMatch? listed = RegExp(r'allScreens\s*=\s*(?:<[^>]*>)?\s*\[([^\]]*)\]').firstMatch(everything);
  final Set<String>? inList = listed == null
      ? null
      : RegExp(r'\w+').allMatches(listed.group(1)!).map((RegExpMatch m) => m.group(0)!).toSet();
  final List<(String, List<String>)> routes = <(String, List<String>)>[
    for (final _Source source in sources)
      if (RegExp(r'\bstub\s*\(').hasMatch(source.code))
        for (final RegExpMatch match in _stubRoute.allMatches(source.code)) (match.group(1)!, _parts(match.group(2)!)),
  ];
  final bool anyQueued = RegExp(r'\bqueued\s*(<[^(]*>)?\(').hasMatch(everything);

  for (final _Source source in sources) {
    final bool logic =
        !source.isScreens &&
        RegExp(r'\b(state|computed|resource|paged|queued|scope|secret|stored)\s*(<[^(]*>)?\(').hasMatch(source.code) &&
        source.code.contains("package:featherline/core.dart");

    each(
      source,
      RegExp(r'''import\s+['"]package:(flutter/material\.dart|flutter/cupertino\.dart|material_ui/|cupertino_ui/)'''),
      'material-import',
      (_) => 'Material and Cupertino are not used with Featherline. Import package:featherline/featherline.dart and use its components.',
    );

    if (logic) {
      each(
        source,
        RegExp(
          r'''import\s+['"]package:(featherline/featherline\.dart|flutter/widgets\.dart|flutter/rendering\.dart)''',
        ),
        'logic-imports-ui',
        (_) => 'A logic file imports package:featherline/core.dart only, so its tests run without drawing. Move what needs widgets to the screens file.',
      );
    }

    for (final RegExpMatch made in _screenMade.allMatches(source.code)) {
      final String name = made.group(1)!;
      final String call = _call(source.code, made.end - 1);
      if (RegExp(r'''^\(\s*['"][^'"]*['"]\s*,\s*(\([^)]*\)|\w+)\s*(=>|\{|async)''').hasMatch(call)) {
        report(
          source,
          made.start,
          'inline-screen',
          'The body of $name is written inline, so hot reload does not show edits to it. Move it to a named function: ${made.group(2)}(path, ${name}View).',
        );
      }
      if (!RegExp(r'\bexamples\s*:').hasMatch(call)) {
        report(
          source,
          made.start,
          'no-examples',
          '$name has no examples. Give it one per state a user can see: examples: [example("loaded", [...]), example("empty", [...])].',
        );
      }
      if (inList != null && !inList.contains(name)) {
        report(
          source,
          made.start,
          'screen-not-listed',
          '$name is not in allScreens, so the check, the pictures and the gallery never see it. Add it to the list.',
        );
      }
    }

    if (source.isScreens) {
      each(
        source,
        RegExp(
          r'''\b(Text|Button|Message|Tile|Markdown|toast)\(\s*(['"])(?:(?!\2)[^$\\\n])*[A-Za-z]{2}(?:(?!\2)[^$\\\n])*\2''',
        ),
        'text-in-screen',
        (RegExpMatch m) =>
            'A text the user reads is written in the screen. Add it to texts.dart in every language and write ${m.group(1)}(texts().name).',
      );
      each(
        source,
        RegExp(
          r'''\b(title|label|hint|empty|subtitle|detail|action)\s*:\s*(['"])(?:(?!\2)[^$\\\n])*[A-Za-z]{2}(?:(?!\2)[^$\\\n])*\2''',
        ),
        'text-in-screen',
        (RegExpMatch m) =>
            'A text the user reads is written in the screen. Add it to texts.dart in every language and write ${m.group(1)}: texts().name.',
      );
      each(
        source,
        RegExp(
          r'\bColors?\(0x|\bColors\.\w|\bColor\.from(ARGB|RGBO)\(|\bEdgeInsets\.|\bfontSize\s*:|\bBorderRadius\.circular\(\s*\d',
        ),
        'literal-style',
        (_) => 'A colour, a padding or a type size is written as a number. Use tokens (tokens.primary, tokens.size(.md)) or a Style, so themes and the check apply.',
      );
    }

    each(
      source,
      RegExp(r'\bsetState\s*\(|\bextends\s+StatefulWidget\b|\b(TextEditing|Scroll|Animation|Page|Tab)Controller\s*\('),
      'managed-state',
      (_) => 'State is managed by hand here. Declare it: state(...) at the top level, session.state(...) for the user, keep("name", () => state(...)) inside a screen or component; Input takes a field or a state.',
    );

    each(
      source,
      RegExp(r'''import\s+['"](package:(http|dio)/|dart:io['"])|\bHttpClient\s*\('''),
      'raw-http',
      (_) => 'A raw HTTP client. Make one api(base, headers:, onUnauthorized:) for the app and call server.get, server.post and the rest, so failures, sign-out and the stand-in work.',
    );

    each(
      source,
      RegExp(
        r'\bfactory\s+\w+\.fromJson\s*\(|\bMap<String,\s*(dynamic|Object\?)>\s+toJson\s*\(|\bjson(Decode|Encode)\s*\(',
      ),
      'hand-json',
      (_) => 'JSON code written by hand. One shape<T>(T.new, {...}) reads and writes the type, and is what api, cache: and queued take.',
    );

    for (final RegExpMatch call in _clientCall.allMatches(source.code)) {
      final String verb = call.group(1)!;
      final String method = call.group(2) ?? (verb == 'page' ? 'GET' : verb.toUpperCase());
      if (verb == 'send' && call.group(2) == null) {
        continue;
      }
      final List<String> called = _parts(call.group(3)!);
      if (routes.isNotEmpty && !routes.any(((String, List<String>) r) => r.$1 == method && _answers(r.$2, called))) {
        report(
          source,
          call.start,
          'route-without-stand-in',
          'No stand-in route answers $method ${call.group(3)!.split('?').first}. Add it to the stub, in the server\'s own format, or examples and tests cannot reach it.',
        );
      }
      if (method != 'GET' && !anyQueued) {
        report(
          source,
          call.start,
          'write-not-queued',
          'A write is sent directly. If the user makes it, put it through session.queued(name, send, shape:) and change what is shown with mutate, so it works offline. Signing in and other calls that must answer now can stay direct.',
        );
      }
    }
  }
  found.sort((Finding a, Finding b) {
    final int byFile = a.file.compareTo(b.file);
    return byFile != 0 ? byFile : a.line.compareTo(b.line);
  });
  return found;
}

/// The findings as text for a person.
String describeFindings(List<Finding> findings) {
  if (findings.isEmpty) {
    return 'No rule is broken.\n';
  }
  final StringBuffer out = StringBuffer();
  for (final Finding finding in findings) {
    out.writeln(finding);
  }
  out.writeln(
    '\n${findings.length} ${findings.length == 1 ? 'place' : 'places'}. Where one is meant, write // featherline: allow <rule> on its line.',
  );
  return out.toString();
}

/// The findings as one line for a tool or an agent.
String rulesReport(List<Finding> findings) =>
    'FEATHERLINE_RULES ${jsonEncode(<String, Object?>{
      'ok': findings.isEmpty,
      'findings': <Object?>[for (final Finding finding in findings) finding.toJson()],
    })}';
