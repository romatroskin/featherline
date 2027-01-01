// Serves the example's screens, writing each page when it is asked for:
//
//   dart run featherline_html:site tool/serve.dart [port]
//   dart run featherline_html:site tool/serve.dart --check
//
// With --check it asks itself for a page, changes what the stand-in server
// says, asks again, and stops.
import 'dart:convert';
import 'dart:io';

import 'package:featherline_html/serve.dart';
import 'package:featherline_html/site.dart';

import 'package:kites_example/order.dart';
import 'package:kites_example/parts.dart';
import 'package:kites_example/screens.dart';
import 'package:kites_example/store.dart';
import 'package:kites_example/server.dart';
import 'package:kites_example/theme.dart';

Future<void> main(List<String> arguments) async {
  final bool check = arguments.contains('--check');
  final int port = check ? 0 : int.parse(arguments.firstOrNull ?? '8080');
  shop.use(recorded(server.answer));
  final HttpServer site = await serveSite(
    <Object>[
      front,
      home,
      order,
      more,
      kiteScreen,
      about,
      ask,
      reviewsScreen,
      parts,
      bag,
      cartScreen,
      checkout,
      signIn,
      account,
      orderScreen,
    ],
    port: port,
    name: 'Kites',
    script: '/app.js',
    light: lightTheme,
    dark: darkTheme,
    // What must be fetched again for every request, and not be left over
    // from the one before.
    fresh: <Object>[kites, kite, reviews, filter, lightOnly, flights],
    files: 'build/site',
  );
  stdout.writeln('http://127.0.0.1:${site.port}/');
  if (!check) {
    return;
  }

  Future<String> page(String path) async {
    final HttpClientRequest request = await HttpClient().get('127.0.0.1', site.port, path);
    final HttpClientResponse response = await request.close();
    return utf8.decodeStream(response);
  }

  void must(bool holds, String what) {
    if (!holds) {
      stderr.writeln('NOT SO: $what');
      exitCode = 1;
    }
  }

  final String first = await page('/kites/heron');
  must(
    first.contains('<title>Heron · Kites</title>') && first.contains('A light-wind delta, 2.1 m'),
    'a page is written when asked for',
  );
  // The shop edits the kite; nothing is rebuilt.
  shopKites[0] = <String, Object?>{...shopKites[0], 'line': 'A light-wind delta, now 2.4 m'};
  final String second = await page('/kites/heron');
  must(
    second.contains('now 2.4 m') && !second.contains('A light-wind delta, 2.1 m'),
    'the next request sees what changed',
  );
  must((await page('/')).contains('now 2.4 m'), 'and so does the list');
  must((await page('/nowhere')).contains('No such page.'), 'an address with no screen is not a page');
  stdout.writeln(exitCode == 0 ? 'All as it should be.' : 'Something is not.');
  await site.close(force: true);
}
