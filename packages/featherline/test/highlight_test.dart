import 'package:featherline/src/core/highlight.dart';
import 'package:flutter_test/flutter_test.dart';

/// The parts of [code] that are not plain, as `kind(text)`.
List<String> marked(String code, String language) => <String>[
  for (final CodePart part in highlightCode(code, language))
    if (part.kind != CodeKind.plain) '$part',
];

String joined(String code, String? language) => highlightCode(code, language).map((CodePart p) => p.text).join();

void main() {
  test('the parts put together are the code, whatever the language', () {
    const String code = 'final a = "x\\"y"; // done\n/* open\n  const b = 1.5e3;\n\'unclosed';
    for (final String? language in <String?>[
      null, 'dart', 'js', 'json', 'yaml', 'sh', 'python', 'sql', 'html', 'diff', 'css', 'rust', 'klingon', //
    ]) {
      expect(joined(code, language), code, reason: '$language');
    }
    expect(joined('', 'dart'), '');
  });

  test('an unknown or missing language is one plain part', () {
    expect(highlightCode('final a = 1;', null).single.kind, CodeKind.plain);
    expect(highlightCode('final a = 1;', 'klingon').single.kind, CodeKind.plain);
    expect(knowsLanguage('Dart'), true);
    expect(knowsLanguage('HTML'), true);
    expect(knowsLanguage('diff'), true);
    expect(knowsLanguage('klingon'), false);
    expect(knowsLanguage(null), false);
  });

  test('Dart: keywords, strings, numbers and both kinds of comment', () {
    expect(marked("final count = state(0); // a value\nvoid main() => runApp('hi');", 'dart'), [
      'keyword(final)',
      'number(0)',
      'comment(// a value)',
      'keyword(void)',
      "string('hi')",
    ]);
    expect(marked('/* a\n b */ const x = 1.5;', 'dart'), [r'comment(/* a\n b */)', 'keyword(const)', 'number(1.5)']);
  });

  test('a keyword inside a longer word, a string or a comment is not a keyword', () {
    expect(marked('finally = isFinal; "final" // final', 'dart'), [
      'keyword(finally)',
      'string("final")',
      'comment(// final)',
    ]);
    expect(marked('final2 return_ x1', 'dart'), isEmpty);
  });

  test('a string ends at its quote, at its line, or with three quotes at three', () {
    expect(marked(r"'it\'s' + 'open", 'dart'), [r"string('it\'s')", "string('open)"]);
    expect(marked("'open\nfinal", 'dart'), ["string('open)", 'keyword(final)']);
    expect(marked("'''a\nb''' final", 'dart'), [r"string('''a\nb''')", 'keyword(final)']);
    expect(marked('`a\nb` const', 'js'), [r'string(`a\nb`)', 'keyword(const)']);
  });

  test('a number takes its dot only before a digit', () {
    expect(marked('1.5 + 2.toString() + 0xFF + a1', 'dart'), ['number(1.5)', 'number(2)', 'number(0xFF)']);
  });

  test('a version inside a longer word is not half a number', () {
    expect(marked('git tag featherline-v0.5.4 && git push', 'sh'), isEmpty);
    expect(marked('open file.2 and x = .5 and 0.5.4', 'sh'), ['number(5)', 'number(0.5.4)']);
  });

  test('JSON: keys are names, other strings are strings', () {
    expect(marked('{"name": "Ana", "age": 31, "admin": true, "tags": ["a"]}', 'json'), [
      'name("name")',
      'string("Ana")',
      'name("age")',
      'number(31)',
      'name("admin")',
      'keyword(true)',
      'name("tags")',
      'string("a")',
    ]);
  });

  test('YAML: keys, comments and values; an address and a time are left alone', () {
    expect(
      marked('name: featherline # the package\nsdk-version: 3.14\nok: true\nurl: http://x.dev\nat: 12:30', 'yaml'),
      [
        'name(name)',
        'comment(# the package)',
        'name(sdk-version)',
        'number(3.14)',
        'name(ok)',
        'keyword(true)',
        'name(url)',
        'name(at)',
        'number(12)',
        'number(30)',
      ],
    );
  });

  test('shell: a comment starts a word; a # inside one does not', () {
    expect(marked('# install\nflutter pub add featherline\necho "a#b" \$# c#d', 'sh'), [
      'comment(# install)',
      'keyword(echo)',
      'string("a#b")',
    ]);
  });

  test('SQL: keywords in any case, and -- comments', () {
    expect(marked("select * FROM todos where done = 'no' -- open ones", 'sql'), [
      'keyword(select)',
      'keyword(FROM)',
      'keyword(where)',
      "string('no')",
      'comment(-- open ones)',
    ]);
  });

  test('HTML: tags, attributes, their values and comments; text between is plain', () {
    expect(marked('<a href="/x" class=\'y\'>final</a><!-- note -->', 'html'), [
      'keyword(a)',
      'name(href)',
      'string("/x")',
      'name(class)',
      "string('y')",
      'keyword(a)',
      'comment(<!-- note -->)',
    ]);
    expect(joined('a < b && c > d', 'html'), 'a < b && c > d');
    expect(marked('a < b && c > d', 'html'), isEmpty);
  });

  test('a diff: lines added, lines taken away, and its headers', () {
    expect(marked('--- a/x\n+++ b/x\n@@ -1 +1 @@\n-old\n+new\n same', 'diff'), [
      r'comment(--- a/x\n)',
      r'comment(+++ b/x\n)',
      r'comment(@@ -1 +1 @@\n)',
      r'removed(-old\n)',
      r'added(+new\n)',
    ]);
  });

  test('short names of a language mean the same', () {
    for (final String name in <String>['ts', 'typescript', 'JS', 'tsx']) {
      expect(marked('const a = 1', name), ['keyword(const)', 'number(1)'], reason: name);
    }
    expect(marked('val a = 1', 'kt'), ['keyword(val)', 'number(1)']);
    expect(marked('def f(): pass', 'py'), ['keyword(def)', 'keyword(pass)']);
  });

  test('very long code is left plain', () {
    final String long = 'final a = 1;\n' * 2000;
    expect(highlightCode(long, 'dart').single.kind, CodeKind.plain);
  });
}
