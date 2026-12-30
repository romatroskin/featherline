/// Makes a page written by `renderSite` live in the browser: taps that are
/// code work, and what reads a state follows it. For the program compiled
/// to JavaScript; `dart:js_interop` is not there anywhere else.
library;

import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:featherline/core.dart' show effect;

import 'src/twins.dart';

@JS('flMorph')
external void _morph(JSString html);

@JS('location.pathname')
external JSString get _pathname;

/// Starts the page the browser is on.
///
/// [screens] are the app's screens. They are named so that they exist: a
/// top-level `final` is not made until it is first used, and a page other
/// than the home page has not used the others.
///
/// The page is written again, by the same code that wrote it for the
/// site, inside an effect: every state read while writing is followed, and
/// when one changes the page is written again and the difference put in
/// place.
void runLive(List<Object> screens, {String base = ''}) {
  String address = _pathname.toDart;
  if (base.isNotEmpty && address.startsWith(base)) {
    address = address.substring(base.length);
  }
  address = address.replaceFirst(RegExp(r'/index\.html$'), '/');
  if (address.length > 1 && address.endsWith('/')) {
    address = address.substring(0, address.length - 1);
  }
  if (address.isEmpty) {
    address = '/';
  }

  List<void Function()> taps = const <void Function()>[];
  globalContext['flTap'] = ((JSNumber number) {
    final int i = number.toDartInt;
    if (i >= 0 && i < taps.length) {
      taps[i]();
    }
  }).toJS;

  effect(() {
    final Body? body = writeBody(address, base: base, live: true);
    if (body == null) {
      return;
    }
    taps = body.taps;
    // The way back was put in by the site, which knew where the page was
    // reached from; the page keeps the one it has.
    _morph(
      body.html.replaceFirst('\u0000back\u0000', '<a data-back></a>').toJS,
    );
  });
}
