// Writes the example's screens out as a website:
//
//   dart run featherline_html:site example/tool/site.dart [folder] [--wasm] [--static]
//
// That command runs this file with `package:featherline` meaning the HTML
// twins, so the screens it imports are compiled against them.
import 'dart:io';

import 'package:featherline_html/site.dart';

import '../lib/screens.dart';
import '../lib/server.dart';

Future<void> main(List<String> arguments) async {
  final String folder = arguments.where((String a) => !a.startsWith('--')).firstOrNull ?? 'build/site';
  // Live pages, with the app compiled for the browser beside them (see
  // example/web/main.dart), unless told `--static`.
  final bool live = !arguments.contains('--static');
  final String app = arguments.contains('--wasm') ? '/app.wasm' : '/app.js';

  // The site's build is answered by the stand-in server, and what it
  // answers is remembered for the pages to carry.
  shop.use(recorded(server.answer));
  final Site site = await renderSite(home, name: 'Kites', script: live ? app : null);

  for (final MapEntry<String, String> page in site.entries) {
    final File file = File('$folder${page.key == '/' ? '' : page.key}/index.html')..createSync(recursive: true);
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
    site.keys.toSet().containsAll(<String>{'/', '/kites/heron', '/kites/kestrel', '/kites/wren', '/about', '/ask'}),
    'every screen that a tap leads to is a page',
  );
  final String front = site['/']!;
  check(front.contains('<h1 class="fl-text fl-title">Kites</h1>'), 'the page title is the h1');
  check(front.contains('href="/kites/heron"'), 'a tile that opens a screen is a link to it');
  check(front.contains('href="/about"'), 'a button that opens a screen is a link to it');
  final String heron = site['/kites/heron']!;
  check(
    heron.contains('<strong>6 km/h</strong>') && heron.contains('<table>') && heron.contains('<details>'),
    'what was fetched is in the page, and markdown is the HTML it stands for',
  );
  check(heron.contains('<title>Heron · Kites</title>'), 'a title that comes from fetched data is the page title');
  check(heron.contains('class="fl-back" href="/"'), 'a page reached from another has a way back');
  check(!site.values.any((String page) => page.contains('fl-loading')), 'no page was written while still loading');
  check(asked == 4, 'the server was asked once for the list and once for each kite, not more ($asked)');
  check(
    !live || (heron.contains('id="fl-answers"') && heron.contains('GET https://shop.example/kites/heron')),
    'a live page carries the answers it was written with',
  );
  check(
    site['/about']!.contains(live ? 'data-tap="' : 'data-needs-app'),
    'a tap that is code is numbered for the script, or marked as needing the app',
  );
  check(site['/about']!.contains('No flights yet.'), 'what a state says at the start is in the page');
  check(!site['/about']!.contains('fl-answers'), 'a page that fetched nothing carries nothing');
  check(!front.contains('\u0000'), 'no marks are left in the text');
  check(
    front.contains('<span class="fl-label">Find a kite</span>') && front.contains('<input type="text" value=""'),
    'a text field is the browser\'s own, with its label',
  );
  final String form = site['/ask']!;
  check(
    form.contains('<input type="email"') && form.contains('<textarea rows="3"'),
    'a form is fields of the right kind',
  );
  check(!form.contains('class="fl-error"'), 'a form shows no errors before it is touched');
  check(flights() == 0, 'no tap was run while the site was written');
  stdout.writeln(exitCode == 0 ? 'All as it should be.' : 'Something is not.');
}
