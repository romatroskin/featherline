// Writes the example's screens out as a website:
//
//   dart run featherline_html:site example/tool/site.dart [folder]
//
// That command runs this file with `package:featherline` meaning the HTML
// twins, so the screens it imports are compiled against them.
import 'dart:io';

import 'package:featherline_html/site.dart';

import '../lib/screens.dart';

void main(List<String> arguments) {
  final String folder = arguments.isEmpty ? 'build/site' : arguments.first;
  final Site site = renderSite(home, name: 'Kites');
  for (final MapEntry<String, String> page in site.entries) {
    final File file = File(
      '$folder${page.key == '/' ? '' : page.key}/index.html',
    )..createSync(recursive: true);
    file.writeAsStringSync(page.value);
    stdout.writeln('${page.key.padRight(18)} ${page.value.length} bytes');
  }

  // What the experiment has to show, checked every time it runs.
  void check(bool holds, String what) {
    if (!holds) {
      stderr.writeln('NOT SO: $what');
      exitCode = 1;
    }
  }

  check(
    site.keys.toSet().containsAll(<String>{
      '/',
      '/kites/heron',
      '/kites/kestrel',
      '/kites/wren',
      '/about',
    }),
    'every screen that a tap leads to is a page',
  );
  final String front = site['/']!;
  check(
    front.contains('<h1 class="fl-text fl-title">Kites</h1>'),
    'the page title is the h1',
  );
  check(
    front.contains('href="/kites/heron"'),
    'a tile that opens a screen is a link to it',
  );
  check(
    front.contains('href="/about"'),
    'a button that opens a screen is a link to it',
  );
  final String heron = site['/kites/heron']!;
  check(
    heron.contains('<strong>6 km/h</strong>') &&
        heron.contains('<table>') &&
        heron.contains('<details>'),
    'markdown is the HTML it stands for',
  );
  check(
    heron.contains('class="fl-back" href="/"'),
    'a page reached from another has a way back',
  );
  check(
    site['/about']!.contains('data-needs-app'),
    'a tap that is not a way to a screen is marked, not faked',
  );
  check(!front.contains('\u0000'), 'no marks are left in the text');
  check(flights == 0, 'no tap was run while the site was written');
  stdout.writeln(exitCode == 0 ? 'All as it should be.' : 'Something is not.');
}
