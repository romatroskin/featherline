/// Writes pages when they are asked for, by a server: the same screens and
/// the same writing as `renderSite`, with data as fresh as the request.
/// Run through `dart run featherline_html:site`.
library;

import 'dart:async';
import 'dart:io';

import 'package:featherline/core.dart' show resetAll;

import 'src/twins.dart';

const Map<String, String> _kinds = <String, String>{
  'js': 'text/javascript',
  'mjs': 'text/javascript',
  'wasm': 'application/wasm',
  'css': 'text/css',
  'html': 'text/html; charset=utf-8',
  'json': 'application/json',
  'png': 'image/png',
  'svg': 'image/svg+xml',
  'map': 'application/json',
};

/// Serves the app's screens as pages on [port].
///
/// [screens] are the app's screens, named so that they exist (a top-level
/// `final` is not made until it is first used). Every page is written
/// from data fetched for that request. Before it, [fresh] is reset: the
/// states that must not be left over from the request before, such as
/// what a visitor typed. Pages are written one at a time, as
/// the app's state is one for the whole program.
///
/// [files] is a folder of things to send as they are: the app compiled for
/// the browser, pictures.
Future<HttpServer> serveSite(
  List<Object> screens, {
  int port = 8080,
  String? name,
  String? script,
  Object? light,
  Object? dark,
  List<Object> fresh = const <Object>[],
  String? files,
  SiteInfo info = const SiteInfo(),
}) async {
  // The site's header is the tabs of its home, the first of the screens.
  siteOf(screens);
  final HttpServer server = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
  Future<void> turn = Future<void>.value();
  server.listen((HttpRequest request) {
    turn = turn.then((_) async {
      final HttpResponse response = request.response;
      try {
        String address = request.uri.path;
        if (files != null && address.contains('.')) {
          final File file = File('$files$address');
          if (!address.contains('..') && file.existsSync()) {
            response.headers.set('content-type', _kinds[address.split('.').last] ?? 'application/octet-stream');
            await response.addStream(file.openRead());
            return;
          }
        }
        if (address.length > 1 && address.endsWith('/')) {
          address = address.substring(0, address.length - 1);
        }
        // What a page's script asks for in place of another page: the
        // little it needs to show it.
        final bool lightly = address.endsWith('/page.json');
        if (lightly) {
          address = address.substring(0, address.length - '/page.json'.length);
          if (address.isEmpty) {
            address = '/';
          }
        }
        // The page it was reached from, when that was one of ours.
        final Uri? referer = Uri.tryParse(request.headers.value('referer') ?? '');
        final String? from = referer != null && referer.host == request.uri.host && referer.path != request.uri.path
            ? (referer.path.length > 1 && referer.path.endsWith('/')
                  ? referer.path.substring(0, referer.path.length - 1)
                  : referer.path)
            : (address == '/' ? null : '/');
        resetAll(fresh);
        final (String, List<String>)? page = await writeDocument(
          address,
          name: name,
          script: script,
          from: from,
          afresh: true,
          light: light as Tokens? ?? Tokens.light,
          dark: dark as Tokens? ?? Tokens.dark,
          info: info,
        );
        if (page == null) {
          response.statusCode = HttpStatus.notFound;
          response.write('No such page.');
        } else {
          response.headers.set('content-type', lightly ? 'application/json' : 'text/html; charset=utf-8');
          response.write(lightly ? pageData(page.$1) : page.$1);
        }
      } catch (error) {
        response.statusCode = HttpStatus.internalServerError;
        response.write('The page could not be written.');
        stderr.writeln('$error');
      } finally {
        await response.close();
      }
    });
  });
  return server;
}
