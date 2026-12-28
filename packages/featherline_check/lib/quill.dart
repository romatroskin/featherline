/// Quill, the inspector: reads and changes a Featherline app while it runs.
///
/// It connects to an app started with `flutter run` (a debug build) over
/// the Dart VM's service, finds the state the app declares at the top
/// level of its files, by name, and asks the framework inside the app to
/// describe it. Run it with `dart run featherline_check:quill`.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:vm_service/vm_service.dart';
import 'package:vm_service/vm_service_io.dart';

/// Something Quill could not do, with words for the person or agent who
/// asked.
class QuillProblem implements Exception {
  /// A problem described by [message].
  const QuillProblem(this.message);

  /// What went wrong and, where known, what to do about it.
  final String message;

  @override
  String toString() => message;
}

/// The web socket address of the VM service at [address], which is what
/// `flutter run` prints: `http://127.0.0.1:53211/AbCd=/`.
String serviceSocket(String address) {
  final Uri given = Uri.parse(address.trim());
  if (given.scheme == 'ws' || given.scheme == 'wss') {
    return given.toString();
  }
  final String path = given.path.endsWith('/') ? given.path : '${given.path}/';
  return given.replace(scheme: given.scheme == 'https' ? 'wss' : 'ws', path: '${path}ws').toString();
}

/// One thing the app declares at the top level of a file.
class Named {
  /// A thing called [name] in [library], held by the app as [instance].
  const Named(this.name, this.library, this.libraryId, this.instance);

  /// The name it is declared under.
  final String name;

  /// The file it is declared in, as the app imports it.
  final String library;

  /// The VM's handle on that file.
  final String libraryId;

  /// The VM's handle on the value, or null while nothing has read it yet:
  /// Dart makes a top-level value the first time it is read.
  final String? instance;
}

/// A connection to one running app.
class Quill {
  Quill._(this._service, this._isolate, this._libraries, this.package, this._prefix);

  final VmService _service;
  final String _isolate;
  final Map<String, String> _libraries;

  /// The app's package name, or its folder when it was started from a file
  /// outside any package.
  final String package;

  /// What the address of each of the app's own files starts with.
  final String _prefix;

  /// Connects to the app whose VM service is at [address]. [package] is the
  /// app's package name; left out, it is taken from the file the app
  /// started from.
  static Future<Quill> connect(String address, {String? package}) async {
    final VmService service;
    try {
      service = await vmServiceConnectUri(serviceSocket(address));
    } on Object catch (error) {
      throw QuillProblem('Could not reach an app at $address. Is `flutter run` still going? ($error)');
    }
    final VM vm = await service.getVM();
    final List<IsolateRef> isolates = vm.isolates ?? <IsolateRef>[];
    if (isolates.isEmpty) {
      throw const QuillProblem('The app has no running Dart code yet. Wait until it is on screen.');
    }
    final IsolateRef main = isolates.firstWhere((IsolateRef i) => i.name == 'main', orElse: () => isolates.first);
    // An app that has only just started has not loaded its files yet.
    Isolate isolate = await service.getIsolate(main.id!);
    for (var tries = 0; isolate.rootLib == null && tries < 20; tries++) {
      await Future<void>.delayed(const Duration(milliseconds: 250));
      isolate = await service.getIsolate(main.id!);
    }
    final libraries = <String, String>{
      for (final LibraryRef library in isolate.libraries ?? <LibraryRef>[])
        if (library.uri != null && library.id != null) library.uri!: library.id!,
    };
    final String root = isolate.rootLib?.uri ?? '';
    if (package != null || root.startsWith('package:')) {
      final String name = package ?? root.substring('package:'.length).split('/').first;
      return Quill._(service, main.id!, libraries, name, 'package:$name/');
    }
    if (!root.contains('/')) {
      throw QuillProblem('Could not tell which package the app is ($root). Pass --package <name>.');
    }
    // Started from a plain file: its folder is the app.
    final String folder = root.substring(0, root.lastIndexOf('/') + 1);
    return Quill._(service, main.id!, libraries, folder, folder);
  }

  /// Ends the connection. The app keeps running.
  Future<void> close() => _service.dispose();

  String _library(String ending) {
    for (final MapEntry<String, String> entry in _libraries.entries) {
      if (entry.key.endsWith(ending)) {
        return entry.value;
      }
    }
    throw QuillProblem(
      'The app does not hold $ending. Quill needs featherline 0.5 or later in the app, in a debug build.',
    );
  }

  String get _core => _library('package:featherline/src/core/quill.dart');
  String get _screen => _library('package:featherline/src/ui/quill.dart');
  String get _navigation => _library('package:featherline/src/ui/screen.dart');

  /// The app's own files, as it imports them.
  List<String> get files => <String>[
    for (final String uri in _libraries.keys)
      if (uri.startsWith(_prefix)) uri,
  ]..sort();

  /// Runs [expression] inside the app, in the file with the VM handle
  /// [library], and returns what the VM answers.
  Future<InstanceRef> _evaluate(String library, String expression, {Map<String, String>? scope}) async {
    final Response answer;
    try {
      answer = await _service.evaluate(_isolate, library, expression, scope: scope);
    } on RPCError catch (error) {
      throw QuillProblem('The app could not run `$expression`: ${error.details ?? error.message}');
    }
    return switch (answer) {
      final InstanceRef value => value,
      final ErrorRef error => throw QuillProblem('`$expression` failed in the app: ${error.message}'),
      _ => throw QuillProblem('`$expression` gave no value.'),
    };
  }

  Future<String> _text(InstanceRef value) async {
    if (value.kind != InstanceKind.kString) {
      return value.valueAsString ?? value.classRef?.name ?? 'null';
    }
    if (value.valueAsStringIsTruncated ?? false) {
      final Obj whole = await _service.getObject(_isolate, value.id!);
      return (whole as Instance).valueAsString ?? '';
    }
    return value.valueAsString ?? '';
  }

  Future<Object?> _json(String library, String expression, {Map<String, String>? scope}) async =>
      jsonDecode(await _text(await _evaluate(library, expression, scope: scope)));

  /// Everything the app declares at the top level of its own files.
  Future<List<Named>> declared() async {
    final found = <Named>[];
    for (final String uri in files) {
      final String id = _libraries[uri]!;
      final library = await _service.getObject(_isolate, id) as Library;
      for (final FieldRef ref in library.variables ?? <FieldRef>[]) {
        final field = await _service.getObject(_isolate, ref.id!) as Field;
        final Object? value = field.staticValue;
        if (value is InstanceRef) {
          if (value.kind == InstanceKind.kPlainInstance) {
            found.add(Named(ref.name!, uri, id, value.id));
          }
        } else {
          found.add(Named(ref.name!, uri, id, null));
        }
      }
    }
    return found;
  }

  /// The app's state by name: each cell, resource, list, form and scope
  /// with its value now. With [only], just the thing of that name.
  Future<Map<String, Object?>> state({String? only}) async {
    final things = <String, Object?>{};
    final notRead = <String>[];
    for (final Named named in await declared()) {
      if (only != null && named.name != only) {
        continue;
      }
      final String? instance = named.instance;
      if (instance == null) {
        notRead.add(named.name);
        continue;
      }
      final Object? described = await _json(_core, 'quillDescribe(x)', scope: <String, String>{'x': instance});
      if (described is Map<String, Object?>) {
        things[named.name] = <String, Object?>{...described, 'in': named.library};
      }
    }
    if (only != null && things.isEmpty && !notRead.contains(only)) {
      throw QuillProblem('The app declares no state called $only at the top level of its files.');
    }
    return <String, Object?>{'state': things, 'notReadYet': notRead};
  }

  /// The recent calls to servers, oldest first.
  Future<Object?> calls() => _json(_core, 'quillCalls()');

  /// What is on screen: every named thing in reading order.
  Future<Object?> see() async {
    await _evaluate(_screen, 'quillLook()');
    await _settle();
    return _json(_screen, 'quillSee()');
  }

  /// The path of the screen on top.
  Future<Object?> where() => _json(_navigation, 'quillWhere()');

  /// Presses the control named [label].
  Future<Object?> tap(String label) => _act('quillTap(${_literal(label)})');

  /// Types [text] into the field named [label].
  Future<Object?> enter(String label, String text) async {
    final String ask = 'quillEnter(${_literal(label)}, ${_literal(text)})';
    final Object? first = await _act(ask);
    // A field without the keyboard was given it; now it takes the text.
    return first is Map<String, Object?> && first['again'] == true ? _act(ask) : first;
  }

  Future<Object?> _act(String expression) async {
    // The screen has to be described before something on it can be found.
    await _evaluate(_screen, 'quillLook()');
    await _settle();
    final Object? done = await _json(_screen, expression);
    await _settle();
    return done;
  }

  /// Opens the screen at [path].
  Future<Object?> go(String path) async {
    await _evaluate(_navigation, 'quillGo(${_literal(path)})');
    await _settle();
    return where();
  }

  /// Goes back one screen.
  Future<Object?> back() async {
    await _evaluate(_navigation, 'quillBack()');
    await _settle();
    return where();
  }

  Future<Named> _find(String name) async {
    for (final Named named in await declared()) {
      if (named.name == name) {
        return named;
      }
    }
    throw QuillProblem('The app declares nothing called $name at the top level of its files.');
  }

  /// Sets the state called [name] to the value of [expression], which is
  /// Dart written as it would be in the file that declares the state:
  /// `3`, `'done'`, `Period.month`.
  Future<Map<String, Object?>> set(String name, String expression) async {
    final Named named = await _find(name);
    await _evaluate(named.libraryId, '$name.set($expression)');
    await _settle();
    return state(only: name);
  }

  /// Fetches the resource or list called [name] again.
  Future<Map<String, Object?>> reload(String name) async {
    final Named named = await _find(name);
    await _evaluate(named.libraryId, '$name.reload()');
    await _settle(const Duration(milliseconds: 800));
    return state(only: name);
  }

  /// Runs [expression] in the app, as if written in [file] (the app's main
  /// file unless given), and returns what it gives, as text.
  Future<String> run(String expression, {String? file}) async {
    final String uri = file == null
        ? files.firstWhere((String f) => f.endsWith('/main.dart'), orElse: () => files.first)
        : files.firstWhere(
            (String f) => f.endsWith(file),
            orElse: () => throw QuillProblem('The app has no file ending in $file.'),
          );
    final String text = await _text(await _evaluate(_libraries[uri]!, expression));
    await _settle();
    return text;
  }

  Future<void> _settle([Duration time = const Duration(milliseconds: 400)]) => Future<void>.delayed(time);
}

/// [text] as a Dart string literal.
String _literal(String text) => jsonEncode(text).replaceAll(r'$', r'\$');

/// Where the address of the running app is looked for when none is given:
/// `flutter run --vmservice-out-file=.dart_tool/quill_uri` writes it there.
const String addressFile = '.dart_tool/quill_uri';

/// The address to connect to: [given], else the `FEATHERLINE_VM_SERVICE`
/// environment variable, else what `flutter run` wrote to [addressFile].
String? findAddress(String? given, {String folder = '.'}) {
  if (given != null && given.isNotEmpty) {
    return given;
  }
  final String? fromEnvironment = Platform.environment['FEATHERLINE_VM_SERVICE'];
  if (fromEnvironment != null && fromEnvironment.isNotEmpty) {
    return fromEnvironment;
  }
  final file = File('$folder/$addressFile');
  return file.existsSync() ? file.readAsStringSync().trim() : null;
}

/// How to use the command.
const String quillUsage =
    '''
Quill reads and changes a Featherline app while it runs.

Start the app so Quill can find it:
  flutter run --vmservice-out-file=$addressFile

Then, from the app's folder:
  dart run featherline_check:quill state            every named state, resource and form, with its value
  dart run featherline_check:quill state <name>     one of them
  dart run featherline_check:quill calls            the recent server calls
  dart run featherline_check:quill see              what is on screen, in reading order
  dart run featherline_check:quill where            the path of the screen on top
  dart run featherline_check:quill tap "<label>"    press a control, then show the screen
  dart run featherline_check:quill enter "<label>" "<text>"
  dart run featherline_check:quill go <path>        open a screen by its path
  dart run featherline_check:quill back
  dart run featherline_check:quill set <name> <dart>     set state: set period Period.month
  dart run featherline_check:quill reload <name>         fetch a resource or list again
  dart run featherline_check:quill run "<dart>"          run Dart in the app's main file

Options: --uri <address flutter run printed>   --package <the app's package name>
The last line printed starts with FEATHERLINE_QUILL and holds the answer as JSON.
''';

/// Runs one command against the app and returns its answer, ready to be
/// written as JSON. [arguments] are the command and what follows it.
Future<Object?> runQuill(Quill quill, List<String> arguments) async {
  String need(int at, String what) => arguments.length > at
      ? arguments[at]
      : throw QuillProblem('`${arguments.first}` needs $what. Run the command without arguments for help.');
  switch (arguments.first) {
    case 'state':
      return quill.state(only: arguments.length > 1 ? arguments[1] : null);
    case 'calls':
      return <String, Object?>{'calls': await quill.calls()};
    case 'see':
      return <String, Object?>{'where': await quill.where(), 'screen': await quill.see()};
    case 'where':
      return quill.where();
    case 'tap':
      return <String, Object?>{'did': await quill.tap(need(1, 'the name of a control')), 'screen': await quill.see()};
    case 'enter':
      return <String, Object?>{
        'did': await quill.enter(need(1, 'the name of a field'), need(2, 'the text to type')),
        'screen': await quill.see(),
      };
    case 'go':
      return <String, Object?>{'where': await quill.go(need(1, 'a path')), 'screen': await quill.see()};
    case 'back':
      return <String, Object?>{'where': await quill.back(), 'screen': await quill.see()};
    case 'set':
      return quill.set(
        need(1, 'the name of a state'),
        arguments.skip(2).join(' ').isEmpty ? need(2, 'a value, written as Dart') : arguments.skip(2).join(' '),
      );
    case 'reload':
      return quill.reload(need(1, 'the name of a resource or list'));
    case 'run':
      return <String, Object?>{'result': await quill.run(arguments.skip(1).join(' '))};
    default:
      throw QuillProblem('There is no command `${arguments.first}`. Run the command without arguments for help.');
  }
}

/// The answer as lines a person can read.
String describeAnswer(Object? answer) => const JsonEncoder.withIndent('  ').convert(answer);

/// The line an agent reads: `FEATHERLINE_QUILL` and the answer as JSON.
String quillReport(Object? answer, {bool ok = true}) =>
    'FEATHERLINE_QUILL ${jsonEncode(<String, Object?>{
      'ok': ok,
      ...(answer is Map<String, Object?> ? answer : <String, Object?>{'answer': answer}),
    })}';
