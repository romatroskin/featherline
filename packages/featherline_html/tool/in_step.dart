// Says whether the HTML twins are in step with Featherline's widgets:
//
//   dart run tool/in_step.dart
//
// For each twin it compares the constructor's arguments with the widget's.
// An argument the twin has and the widget has not is a mistake, and fails.
// An argument the widget has and the twin has not is a gap: a screen that
// uses it will not build as a page, and the table says so.
import 'dart:io';

/// The constructor of [name] in [source]: its arguments in order before the
/// braces, and those in them.
(List<String>, Set<String>)? arguments(String source, String name) {
  final RegExpMatch? start = RegExp('\\n  (?:const )?$name\\(').firstMatch(source);
  if (start == null) {
    return null;
  }
  int depth = 1;
  int at = start.end;
  while (at < source.length && depth > 0) {
    final String c = source[at];
    if (c == '(') depth++;
    if (c == ')') depth--;
    at++;
  }
  final String inside = source.substring(start.end, at - 1).replaceAll(RegExp(r'//[^\n]*'), '');
  final int brace = inside.indexOf('{');
  List<String> names(String text) => <String>[
    for (final RegExpMatch m in RegExp(r'(?:this|super)\.(\w+)').allMatches(text)) m[1]!,
  ];
  return (
    names(brace == -1 ? inside : inside.substring(0, brace)),
    brace == -1 ? <String>{} : names(inside.substring(brace)).toSet(),
  );
}

void main() {
  final String twins = <String>[
    for (final FileSystemEntity file in Directory('lib/src').listSync())
      if (file is File && file.path.endsWith('.dart')) file.readAsStringSync(),
  ].join('\n');
  final String widgets = <String>[
    for (final FileSystemEntity file in Directory('../featherline/lib/src/ui').listSync())
      if (file is File && file.path.endsWith('.dart')) file.readAsStringSync(),
  ].join('\n');

  // What every widget takes and no page needs: Flutter's key.
  const Set<String> notForPages = <String>{'key'};

  final List<String> names = <String>[
    for (final RegExpMatch m in RegExp(r'\nclass ([A-Z]\w*) extends View \{').allMatches(twins)) m[1]!,
    // The theme's twins are not components, and are checked the same way.
    'Style', 'Styles', 'Tokens',
  ];
  bool wrong = false;
  stdout.writeln('| Component | In step | The widget also takes |');
  stdout.writeln('|---|---|---|');
  for (final String name in names) {
    final (List<String>, Set<String>)? twin = arguments(twins, name);
    final (List<String>, Set<String>)? widget = arguments(widgets, name);
    // Names Featherline hands on from Flutter have no widget of its own to
    // compare with.
    if (const <String>{'Expanded', 'Spacer', 'SizedBox'}.contains(name)) {
      stdout.writeln('| `$name` | Flutter\'s | |');
      continue;
    }
    if (twin == null || widget == null) {
      stdout.writeln('| `$name` | no: ${widget == null ? 'Featherline has no such widget' : 'not read'} | |');
      wrong = true;
      continue;
    }
    final bool sameOrder = twin.$1.join(',') == widget.$1.join(',');
    final Set<String> extra = twin.$2.difference(widget.$2);
    final Set<String> missing = widget.$2.difference(twin.$2).difference(notForPages);
    wrong = wrong || !sameOrder || extra.isNotEmpty;
    final String verdict = sameOrder && extra.isEmpty
        ? 'yes'
        : !sameOrder
        ? 'NO: takes (${twin.$1.join(', ')}), the widget (${widget.$1.join(', ')})'
        : 'NO: has ${extra.join(', ')}, which the widget has not';
    stdout.writeln('| `$name` | $verdict | ${missing.map((String m) => '`$m`').join(', ')} |');
  }
  if (wrong) {
    stderr.writeln('A twin is out of step with its widget.');
    exitCode = 1;
  }
}
