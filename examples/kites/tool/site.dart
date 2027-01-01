// Writes the example's screens out as a website:
//
//   dart run featherline_html:site tool/site.dart [folder] [--wasm] [--static]
//       [--base=/kites] [--url=https://example.com]
//
// `--base` is for a site that is not at the root of its host, and `--url`
// is the host it is served from; together they are what the demonstration
// at featherline.puffpuff.dev/kites is built with (see tool/demo.sh).
//
// That command runs this file with `package:featherline` meaning the HTML
// twins, so the screens it imports are compiled against them.
import 'dart:io';

import 'package:featherline_html/site.dart';

import 'package:kites_example/order.dart';
import 'package:kites_example/screens.dart';
import 'package:kites_example/store.dart';
import 'package:kites_example/server.dart';
import 'package:kites_example/theme.dart';

Future<void> main(List<String> arguments) async {
  final String folder = arguments.where((String a) => !a.startsWith('--')).firstOrNull ?? 'build/site';
  // Live pages, with the app compiled for the browser beside them (see
  // web/main.dart), unless told `--static`.
  final bool live = !arguments.contains('--static');
  final String app = arguments.contains('--wasm') ? '/app.wasm' : '/app.js';
  String option(String name, String otherwise) =>
      arguments
          .where((String a) => a.startsWith('--$name='))
          .map((String a) => a.substring(name.length + 3))
          .firstOrNull ??
      otherwise;
  final String base = option('base', '');

  // The site's build is answered by the stand-in server, and what it
  // answers is remembered for the pages to carry.
  shop.use(recorded(server.answer));
  final Site site = await renderSite(
    front,
    // What no link leads to while the cart is empty and nobody is signed in.
    also: <Object>[cartScreen, checkout, signIn, account],
    base: base,
    name: 'Kites',
    script: live ? app : null,
    // The shop's own theme, the one its app is given.
    light: lightTheme,
    dark: darkTheme,
    // What the shop says of itself to a search engine, and to a chat that
    // shows a link as a card.
    info: SiteInfo(
      url: option('url', 'https://kites.example'),
      description: 'Kites for light wind, made to order.',
      descriptions: <String, String>{'/about': 'Who makes the kites, and how many have flown.'},
    ),
  );

  for (final MapEntry<String, String> page in site.entries) {
    // An address that ends in a file's name is a file: the sitemap, robots.txt.
    final bool isFile = page.key.split('/').last.contains('.');
    final File file = File(isFile ? '$folder${page.key}' : '$folder${page.key == '/' ? '' : page.key}/index.html')
      ..createSync(recursive: true);
    file.writeAsStringSync(page.value);
    stdout.writeln('${page.key.padRight(18)} ${page.value.length} bytes');
  }
  // What the build must come to, said here so that a run in CI fails loudly
  // if the example stops being a whole site. The tests in `test/` say the
  // rest.
  const Set<String> pages = <String>{
    '/',
    '/shop',
    '/order',
    '/more',
    '/kites/heron',
    '/kites/kestrel',
    '/kites/wren',
    '/about',
    '/ask',
    '/reviews',
    '/parts',
    '/sitemap.xml',
    '/robots.txt',
  };
  if (!site.keys.toSet().containsAll(pages) || site.values.any((String page) => page.contains('fl-loading"'))) {
    stderr.writeln('The example did not come out whole: ${site.keys.join(' ')}');
    exitCode = 1;
  }
}
