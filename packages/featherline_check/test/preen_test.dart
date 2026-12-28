import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  // Preen works out a theme in a browser by the same steps as the
  // framework's `Tokens.from`. Its own test, run in Node, holds it to the
  // examples the framework's test is held to.
  test('Preen gives the themes the framework gives', () async {
    final ProcessResult node;
    try {
      node = await Process.run('node', <String>['--version']);
    } on ProcessException {
      markTestSkipped('Node is not installed here.');
      return;
    }
    if (node.exitCode != 0) {
      markTestSkipped('Node is not installed here.');
      return;
    }
    final bool here = File('test/preen_test.mjs').existsSync();
    final ProcessResult run = await Process.run('node', <String>[
      here ? 'test/preen_test.mjs' : 'packages/featherline_check/test/preen_test.mjs',
      here ? '../featherline/test/brand_vectors.json' : 'packages/featherline/test/brand_vectors.json',
    ]);
    expect('${run.stdout}${run.stderr}', contains('PREEN_OK'));
    expect(run.exitCode, 0);
  });
}
