// The core is plain Dart: state, fetching, forms, shapes and Markdown's
// reader run in a server, a command-line tool or a browser script with no
// Flutter in the program. Writing an app's screens out as HTML depends on
// it. This holds only while no file of the core imports Flutter, so the
// rule is checked and not left to memory.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('no file of the core imports Flutter or dart:ui', () {
    final Directory core = Directory('lib/src/core');
    final RegExp forbidden = RegExp(
      r'''^\s*(?:import|export)\s+['"](package:flutter/|package:flutter_|dart:ui)''',
      multiLine: true,
    );
    final List<String> found = <String>[
      for (final FileSystemEntity file in core.listSync(recursive: true))
        if (file is File && file.path.endsWith('.dart'))
          for (final RegExpMatch match in forbidden.allMatches(file.readAsStringSync()))
            '${file.path}: ${match[0]!.trim()}',
    ];
    expect(found, isEmpty, reason: 'The core must stay plain Dart. Put what needs Flutter under lib/src/ui.');
  });

  test('core.dart gives only the core', () {
    final String library = File('lib/core.dart').readAsStringSync();
    final Iterable<String> outside = RegExp(r"export '([^']+)'")
        .allMatches(library)
        .map((RegExpMatch m) => m[1]!)
        .where((String path) => !path.startsWith('src/core/'));
    expect(outside, isEmpty);
  });
}
