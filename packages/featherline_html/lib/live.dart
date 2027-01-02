/// Makes a page written by `renderSite` live in the browser: taps that are
/// code work, and what reads a state follows it. For the program compiled
/// to JavaScript; `dart:js_interop` is not there anywhere else.
library;

import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:featherline/core.dart'
    show Api, Cell, Field, Store, Transport, effect, openSecretStore, openStore, setSystemLocale;

import 'src/twins.dart';

@JS('flMorph')
external void _morph(JSString html);

@JS('flAsk')
external JSPromise<JSBoolean> _ask(
  JSString title,
  JSString? detail,
  JSString action,
  JSString? cancel,
  JSBoolean danger,
);

@JS('flToast')
external JSPromise<JSBoolean> _toast(JSString text, JSString? action, JSNumber milliseconds);

@JS('flOpen')
external void _goTo(JSString address);

@JS('requestAnimationFrame')
external void _nextFrame(JSFunction frame);

@JS('matchMedia')
external JSObject _media(JSString query);

@JS('location.pathname')
external JSString get _pathname;

@JS('document.getElementById')
external JSObject? _byId(JSString id);

@JS('document.querySelector')
external JSObject? _first(JSString selector);

@JS('document.title')
external set _title(JSString title);

@JS('localStorage.getItem')
external JSString? _kept(JSString key);

@JS('localStorage.setItem')
external void _keep(JSString key, JSString value);

@JS('localStorage.removeItem')
external void _forget(JSString key);

/// What the app saves, kept by the browser for this site: the same `stored`
/// state the app keeps on a device. A browser that refuses (private
/// browsing, storage turned off) keeps it for the visit only.
class _BrowserStore implements Store {
  _BrowserStore(this.prefix);

  final String prefix;
  final Map<String, String> _held = <String, String>{};

  @override
  Future<void> load() async {}

  @override
  String? read(String key) {
    try {
      return _kept('$prefix$key'.toJS)?.toDart ?? _held[key];
    } catch (_) {
      return _held[key];
    }
  }

  @override
  Future<void> write(String key, String value) async {
    _held[key] = value;
    try {
      _keep('$prefix$key'.toJS, value.toJS);
    } catch (_) {}
  }

  @override
  Future<void> delete(String key) async {
    _held.remove(key);
    try {
      _forget('$prefix$key'.toJS);
    } catch (_) {}
  }
}

/// Starts the page the browser is on.
///
/// [screens] are the app's screens. They are named so that they exist: a
/// top-level `final` is not made until it is first used, and a page other
/// than the home page has not used the others.
///
/// [base] is what the site's addresses begin with when it is not at the
/// root of its host, as given to `renderSite`. [otherwise] answers what a
/// page does not carry, in place of the network: for a site with no server
/// behind it, such as a demonstration.
///
/// [apis] are given the answers the page carries: what the site fetched to
/// write it. The page is first written here once nothing in it is still
/// loading, so it never goes back to "Loading" on its way to what it
/// already shows.
///
/// From then on the page is written again, by the same code that wrote it
/// for the site, inside an effect: every state read while writing is
/// followed, and when one changes the page is written again and the
/// difference put in place.
Future<void> runLive(
  List<Object> screens, {
  List<Api> apis = const <Api>[],
  String base = '',
  Transport? otherwise,
}) async {
  // What a page does not carry is asked of the network, or of [otherwise].
  Transport through(Map<String, Object?> answers) =>
      otherwise == null ? answered(answers) : answered(answers, otherwise: otherwise);

  // The screen's address, from the browser's: without the site's base,
  // and as a screen's path is written.
  String addressOf(String path) {
    String address = path;
    if (base.isNotEmpty && address.startsWith(base)) {
      address = address.substring(base.length);
    }
    address = address.replaceFirst(RegExp(r'/index\.html$'), '/');
    if (address.length > 1 && address.endsWith('/')) {
      address = address.substring(0, address.length - 1);
    }
    return address.isEmpty ? '/' : address;
  }

  final String address = addressOf(_pathname.toDart);
  // The page shown. It changes when the reader goes to another page of
  // the site, which is then written here and not loaded.
  final Cell<String> shown = Cell<String>(address);

  // The site's header is the tabs of its home, the first of the screens.
  siteOf(screens);
  // The language the page was written in, which the app goes on in.
  final JSObject? root = _first('html'.toJS);
  final String lang = root == null ? '' : ((root['lang'] as JSString?)?.toDart ?? '');
  if (lang.isNotEmpty) {
    setSystemLocale(lang);
  }
  // The site's name, as the page it is on was given it.
  final JSObject? named = _first('meta[name=application-name]'.toJS);
  if (named != null) {
    siteName = (named['content']! as JSString).toDart;
  }

  final JSObject? carried = _byId('fl-answers'.toJS);
  if (carried != null) {
    final Map<String, Object?> answers =
        jsonDecode((carried['textContent']! as JSString).toDart) as Map<String, Object?>;
    for (final Api one in apis) {
      one.use(through(answers));
    }
  } else if (otherwise != null) {
    for (final Api one in apis) {
      one.use(otherwise);
    }
  }

  // What the app saved on an earlier visit, before the page is first
  // written here: a page is built with nothing saved, and becomes the
  // reader's own once this is read. Secrets are kept apart, as on a device.
  await openStore(_BrowserStore('fl:$base:'));
  await openSecretStore(_BrowserStore('fl-secret:$base:'));

  // A question, a notice and a passing word are the browser's to show.
  useDialogs(
    ask: (String title, String? detail, String action, String? cancel, bool danger) async =>
        (await _ask(title.toJS, detail?.toJS, action.toJS, cancel?.toJS, danger.toJS).toDart).toDart,
    toast: (String text, String? action, Duration duration) async =>
        (await _toast(text.toJS, action?.toJS, duration.inMilliseconds.toJS).toDart).toDart,
    // A screen opened from code: the page's script goes there, as it does
    // for a link.
    go: (String to) => _goTo('$base$to'.toJS),
  );

  // A number that eases (`Animated`, a `Pull` let go) moves with the
  // browser's frames, and not at all for a reader who asked for less.
  nextFrame = (void Function(double milliseconds) frame) =>
      _nextFrame(((JSNumber milliseconds) => frame(milliseconds.toDartDouble)).toJS);
  reducedMotion = (_media('(prefers-reduced-motion: reduce)'.toJS)['matches']! as JSBoolean).toDart;

  // Escape, or a press beside a sheet, closes it.
  globalContext['flCloseSheet'] = (() => close<Object?>()).toJS;

  List<void Function()> taps = const <void Function()>[];
  globalContext['flTap'] = ((JSNumber number) {
    final int i = number.toDartInt;
    if (i >= 0 && i < taps.length) {
      taps[i]();
    }
  }).toJS;

  // What the user does in a field: typing sets its state, leaving it
  // touches a form field so that its error may show, Return sends.
  List<Input> inputs = const <Input>[];
  globalContext['flField'] = ((JSNumber number, JSString what, JSString text) {
    final int i = number.toDartInt;
    if (i < 0 || i >= inputs.length) {
      return;
    }
    final Input input = inputs[i];
    switch (what.toDart) {
      case 'input':
        input.value.set(text.toDart);
      case 'left':
        final Cell<String> value = input.value;
        if (value is Field<String>) {
          value.touch();
        }
      case 'submit':
        input.onSubmit?.call();
    }
  }).toJS;

  // What is chosen in the browser's own controls: a select, a radio, a date.
  List<void Function(String text)> sets = const <void Function(String text)>[];
  globalContext['flSet'] = ((JSNumber number, JSString text) {
    final int i = number.toDartInt;
    if (i >= 0 && i < sets.length) {
      sets[i](text.toDart);
    }
  }).toJS;

  List<void Function(bool value)> checks = const <void Function(bool value)>[];
  globalContext['flCheck'] = ((JSNumber number, JSBoolean value) {
    final int i = number.toDartInt;
    if (i >= 0 && i < checks.length) {
      checks[i](value.toDart);
    }
  }).toJS;

  // Going to another page of the site. The page's script asks for that
  // page and hands over what it was written with ([carried], its answers);
  // once everything the page shows is here, it can be shown with `flShow`.
  // False when no screen is at that address: the browser then loads it.
  String next = address;
  globalContext['flGo'] = ((JSString path, JSString? carried) {
    return (() async {
      final String to = addressOf(path.toDart);
      if (carried != null) {
        final Map<String, Object?> answers = jsonDecode(carried.toDart) as Map<String, Object?>;
        for (final Api one in apis) {
          one.use(through(answers));
        }
      }
      if (await settledBody(to, base: base, live: true) == null) {
        return false.toJS;
      }
      next = to;
      return true.toJS;
    })().toJS;
  }).toJS;
  globalContext['flShow'] = (() => shown.set(next)).toJS;

  await settledBody(address, base: base, live: true);
  effect(() {
    final Body? body = writeBody(shown(), base: base, live: true);
    if (body == null) {
      return;
    }
    // The title follows what is shown: another page, or the same address
    // once a guard lets its own screen through.
    final String? name = siteName;
    _title = (name == null || name == body.title ? body.title : '${body.title} · $name').toJS;
    taps = body.taps;
    inputs = body.inputs;
    checks = body.checks;
    sets = body.sets;
    // The way back was put in by the site, which knew where the page was
    // reached from; the page keeps the one it has. So does what it carries.
    _morph(body.html.replaceFirst('\u0000back\u0000', '<a data-back></a>').toJS);
  });
}
