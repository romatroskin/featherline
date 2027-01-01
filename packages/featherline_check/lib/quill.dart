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
import 'dart:isolate' as isolates;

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

/// The web socket address of the VM service at [address], which is any of
/// the addresses `flutter run` prints: the VM service's own
/// (`http://127.0.0.1:53211/AbCd=/`), its web socket, or the link to
/// Flutter DevTools, which carries the service's address inside it
/// (`http://127.0.0.1:9100?uri=http://127.0.0.1:53211/AbCd=/` or
/// `http://127.0.0.1:53211/AbCd=/devtools/?uri=ws://…/ws`).
String serviceSocket(String address) {
  Uri given = Uri.parse(address.trim());
  final String? inside = given.queryParameters['uri'];
  if (inside != null && inside.isNotEmpty) {
    // A DevTools link: the app is the address it was given.
    given = Uri.parse(inside);
  } else if (given.pathSegments.contains('devtools')) {
    // DevTools as the app itself serves it, under the service's path.
    final List<String> before = given.pathSegments.takeWhile((String part) => part != 'devtools').toList();
    given = given.replace(pathSegments: <String>[...before, ''], query: '');
  }
  if (given.scheme == 'ws' || given.scheme == 'wss') {
    return given.replace(query: '').toString().replaceFirst(RegExp(r'\?$'), '');
  }
  final String path = given.path.endsWith('/') ? given.path : '${given.path}/';
  return given
      .replace(scheme: given.scheme == 'https' ? 'wss' : 'ws', path: '${path}ws', query: '')
      .toString()
      .replaceFirst(RegExp(r'\?$'), '');
}

/// One thing the app declares at the top level of a file.
class Named {
  /// A thing called [name] in [library], held by the app as [instance].
  const Named(this.name, this.library, this.libraryId, this.reference);

  /// The name it is declared under.
  final String name;

  /// The file it is declared in, as the app imports it.
  final String library;

  /// The VM's handle on that file.
  final String libraryId;

  /// The VM's reference to the value, or null while nothing has read it
  /// yet: Dart makes a top-level value the first time it is read.
  final InstanceRef? reference;
}

/// The types Featherline's own state has. A value of one of these that
/// nothing has read yet is read by Quill, so it can be listed.
const List<String> _stateTypes = <String>[
  'Cell', 'Stored', 'Field', 'Computed', 'Resource', 'Paged', 'Resources', 'FormGroup', 'Scope', 'Api', 'Outbox', //
];

bool _isStateType(String? type) =>
    type != null && _stateTypes.any((String known) => type == known || type.startsWith('$known<'));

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
      'The app does not hold $ending. Quill needs featherline 0.4.3 or later in the app, in a debug build.',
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
            found.add(Named(ref.name!, uri, id, value));
          }
        } else if (_isStateType(field.declaredType?.name)) {
          // Nothing has read it yet, so Dart has not made it. Reading it
          // makes it; state does nothing by being made.
          try {
            found.add(Named(ref.name!, uri, id, await _evaluate(id, ref.name!)));
          } on QuillProblem {
            found.add(Named(ref.name!, uri, id, null));
          }
        }
      }
    }
    return found;
  }

  /// The VM's handle on each thing the last listing found, by name.
  final Map<String, String> _handles = <String, String>{};

  /// A name that says the value is not for showing. The app itself hides
  /// what it keeps with `secret`; this covers the state around it, such as
  /// the field a token is typed into.
  static final RegExp _private = RegExp(r'password|passcode|secret|token(?!s)', caseSensitive: false);

  /// [described] with its value left out when [name] says it is private.
  static Map<String, Object?> _guarded(String name, Map<String, Object?> described) {
    final Object? value = described['value'];
    if (!_private.hasMatch(name) || value is! String || value.isEmpty) {
      return described;
    }
    return <String, Object?>{...described, 'value': '(hidden)', 'hidden': true};
  }

  /// Describes many things with one question to the app.
  Future<List<Object?>> _describeAll(List<String> instances) async {
    if (instances.isEmpty) {
      return <Object?>[];
    }
    final scope = <String, String>{for (var i = 0; i < instances.length; i++) 'x$i': instances[i]};
    final Object? answer = await _json(_core, 'quillDescribeAll(<Object?>[${scope.keys.join(', ')}])', scope: scope);
    return answer! as List<Object?>;
  }

  /// What the screens now open keep for themselves with `keep`: name, the
  /// path of the screen, and the VM's handle on the thing.
  Future<List<(String, String, InstanceRef)>> _kept() async {
    final String watch;
    try {
      watch = _library('package:featherline/src/ui/watch.dart');
    } on QuillProblem {
      // A program without screens keeps nothing.
      return <(String, String, InstanceRef)>[];
    }
    final InstanceRef list = await _evaluate(watch, 'quillKept()');
    final whole = await _service.getObject(_isolate, list.id!) as Instance;
    final List<Object?> elements = whole.elements ?? <Object?>[];
    final found = <(String, String, InstanceRef)>[];
    for (var i = 0; i + 2 < elements.length; i += 3) {
      final Object? name = elements[i];
      final Object? owner = elements[i + 1];
      final Object? thing = elements[i + 2];
      if (name is InstanceRef && owner is InstanceRef && thing is InstanceRef && thing.id != null) {
        if (thing.kind == InstanceKind.kPlainInstance) {
          found.add((name.valueAsString ?? '', owner.valueAsString ?? '', thing));
        }
      }
    }
    return found;
  }

  /// The most of a list or map that is looked into, and the most objects
  /// opened for one listing: enough for an app's state, and a bound on an
  /// app that holds thousands of rows.
  static const int _mostOfOne = 20;
  static const int _mostOpened = 150;

  bool _isOurs(InstanceRef value) => value.classRef?.library?.uri?.startsWith(_prefix) ?? false;

  static bool _isCollection(InstanceRef value) =>
      value.kind == InstanceKind.kList || value.kind == InstanceKind.kMap || value.kind == InstanceKind.kSet;

  /// Whether [value] may hold state: an object of the app's own, or a list
  /// or map, which may hold such objects or state itself.
  bool _mayHoldState(InstanceRef value) =>
      value.id != null && (value.kind == InstanceKind.kPlainInstance || _isCollection(value));

  /// What [instance] holds that may itself be or hold state: the fields of
  /// an object, the items of a list, the values of a map. Each comes with
  /// what to add to the holder's name: `.query`, `[0]`, `[open]`.
  Future<List<(String, InstanceRef)>> _children(InstanceRef instance) async {
    final Obj whole = await _service.getObject(_isolate, instance.id!, count: _mostOfOne);
    if (whole is! Instance) {
      return <(String, InstanceRef)>[];
    }
    final found = <(String, InstanceRef)>[];
    for (final BoundField field in whole.fields ?? <BoundField>[]) {
      final Object? name = field.name;
      final Object? value = field.value;
      if (name is String && value is InstanceRef && _mayHoldState(value)) {
        found.add(('.${name.startsWith('_') ? name.substring(1) : name}', value));
      }
    }
    final List<Object?> elements = whole.elements ?? <Object?>[];
    for (var i = 0; i < elements.length && i < _mostOfOne; i++) {
      if (elements[i] case final InstanceRef value when _mayHoldState(value)) {
        found.add(('[$i]', value));
      }
    }
    final List<MapAssociation> pairs = whole.associations ?? <MapAssociation>[];
    for (var i = 0; i < pairs.length && i < _mostOfOne; i++) {
      final Object? key = pairs[i].key;
      if (pairs[i].value case final InstanceRef value when _mayHoldState(value)) {
        found.add(('[${key is InstanceRef ? key.valueAsString ?? i : i}]', value));
      }
    }
    return found;
  }

  /// The app's state by name: each cell, resource, list, form and scope
  /// with its value now, whether declared at the top level of a file or
  /// kept by a screen that is open. State inside an object of the app's own
  /// is listed as `object.field`. With [only], just the thing of that name.
  Future<Map<String, Object?>> state({String? only}) async {
    // Name, where it is, and the VM's reference to it.
    var level = <(String, Map<String, Object?>, InstanceRef)>[];
    final notReadYet = <String>[];
    for (final Named named in await declared()) {
      final InstanceRef? instance = named.reference;
      if (instance == null) {
        notReadYet.add(named.name);
      } else {
        level.add((named.name, <String, Object?>{'in': named.library}, instance));
      }
    }
    for (final (String name, String owner, InstanceRef instance) in await _kept()) {
      level.add((name, <String, Object?>{'keptBy': owner}, instance));
    }

    _handles.clear();
    final things = <String, Object?>{};
    var opened = 0;
    // State may sit inside an object of the app's own, or in a list or map
    // inside that: look up to three levels in.
    for (var depth = 0; depth <= 3 && level.isNotEmpty; depth++) {
      final List<Object?> described = await _describeAll(<String>[for (final entry in level) entry.$3.id!]);
      final next = <(String, Map<String, Object?>, InstanceRef)>[];
      for (var i = 0; i < level.length; i++) {
        final (String name, Map<String, Object?> where, InstanceRef instance) = level[i];
        if (described[i] case final Map<String, Object?> known) {
          things[name] = <String, Object?>{..._guarded(name, known), ...where};
          _handles[name] = instance.id!;
        } else if (depth < 3 && opened < _mostOpened && (_isOurs(instance) || (depth > 0 && _isCollection(instance)))) {
          opened++;
          for (final (String suffix, InstanceRef value) in await _children(instance)) {
            next.add(('$name$suffix', where, value));
          }
        }
      }
      level = next;
    }

    if (only != null) {
      things.removeWhere((String name, Object? _) => name != only);
      if (things.isEmpty) {
        throw QuillProblem(
          notReadYet.contains(only)
              ? 'Nothing in the app has read $only yet, so it has no value.'
              : 'The app has no state called $only, at the top level of its files or kept by an open screen.',
        );
      }
      return <String, Object?>{'state': things};
    }
    return <String, Object?>{'state': things, if (notReadYet.isNotEmpty) 'notReadYet': notReadYet};
  }

  /// The Dart files under [folder]'s `lib` that were changed after the app
  /// last loaded its code: its start, or its last hot reload that went
  /// through. They are not in the running app. Empty when the app cannot
  /// say when that was.
  Future<List<String>> changedSinceLoaded({String folder = '.'}) async {
    final Object? loaded;
    try {
      loaded = await _json(_core, 'quillLoadedAt()');
    } on QuillProblem {
      return <String>[];
    }
    final lib = Directory('$folder/lib');
    if (loaded is! String || !lib.existsSync()) {
      return <String>[];
    }
    // A second's grace: the clocks of a computer and a phone differ a little.
    final DateTime since = DateTime.parse(loaded).add(const Duration(seconds: 1));
    final changed = <String>[
      for (final FileSystemEntity entry in lib.listSync(recursive: true))
        if (entry is File && entry.path.endsWith('.dart') && entry.lastModifiedSync().toUtc().isAfter(since))
          entry.path.startsWith('$folder/') ? entry.path.substring(folder.length + 1) : entry.path,
    ]..sort();
    return changed;
  }

  /// The recent calls to servers, oldest first.
  Future<Object?> calls() => _json(_core, 'quillCalls()');

  /// What is on screen: every named thing in reading order.
  Future<Object?> see() async {
    await _evaluate(_screen, 'quillLook()');
    await _settle();
    return _json(_screen, 'quillSee()');
  }

  /// Saves a picture of the app's screen as a PNG at [path] and says where
  /// it is, so that whoever asked can look at it.
  Future<Map<String, Object?>> picture(String path) async {
    final List<int> bytes = await _pictureFromApp() ?? await _pictureFromEngine();
    final file = File(path);
    file.parent.createSync(recursive: true);
    file.writeAsBytesSync(bytes);
    return <String, Object?>{'picture': file.absolute.path, 'bytes': bytes.length};
  }

  /// The picture as the app itself draws it, or null when the app is too
  /// old to be asked.
  Future<List<int>?> _pictureFromApp() async {
    try {
      await _evaluate(_screen, 'quillPictureStart()');
    } on QuillProblem {
      return null;
    }
    // Drawing takes a moment; ask until it is there.
    for (var tries = 0; tries < 40; tries++) {
      await Future<void>.delayed(const Duration(milliseconds: 150));
      final Object? answer = await _json(_screen, 'quillPictureResult()');
      if (answer is Map<String, Object?>) {
        if (answer['png'] case final String png when png.isNotEmpty) {
          return base64Decode(png);
        }
        if (answer['problem'] case final String problem) {
          throw QuillProblem('The app could not take a picture of its screen: $problem');
        }
      }
    }
    throw const QuillProblem('The app did not finish a picture of its screen in six seconds.');
  }

  /// The picture as Flutter's engine takes it. Not every engine can.
  Future<List<int>> _pictureFromEngine() async {
    final Response answer;
    try {
      answer = await _service.callMethod('_flutter.screenshot');
    } on RPCError catch (error) {
      throw QuillProblem('The app could not take a picture of its screen: ${error.details ?? error.message}');
    }
    final Object? encoded = answer.json?['screenshot'];
    if (encoded is! String || encoded.isEmpty) {
      throw const QuillProblem('The app gave no picture of its screen.');
    }
    return base64Decode(encoded);
  }

  /// The path of the screen on top.
  Future<Object?> where() => _json(_navigation, 'quillWhere()');

  /// Presses the control named [label].
  Future<Object?> tap(String label) => _act('quillTap(${_literal(label)})');

  /// Raises the value named [label] a step: a stepper, a slider.
  Future<Object?> raise(String label) => _step('quillRaise', label);

  /// Lowers the value named [label] a step.
  Future<Object?> lower(String label) => _step('quillLower', label);

  Future<Object?> _step(String function, String label) async {
    try {
      return await _act('$function(${_literal(label)})');
    } on QuillProblem catch (problem) {
      // An app from before 0.6.1 has no such function to run.
      if (problem.message.contains('could not run') || problem.message.contains('failed in the app')) {
        throw QuillProblem('${problem.message} (Raising and lowering needs featherline 0.6.1 in the app.)');
      }
      rethrow;
    }
  }

  /// Swipes a finger across what is named [label], towards [direction].
  Future<Object?> swipe(String label, String direction) =>
      _gesture('quillSwipe(${_literal(label)}, ${_literal(direction)})');

  /// Holds a finger on what is named [label].
  Future<Object?> hold(String label) => _gesture('quillHold(${_literal(label)})');

  /// Drags what is named [label] by [dx] and [dy]; with [held], after
  /// resting on it.
  Future<Object?> drag(String label, double dx, double dy, {bool held = false}) =>
      _gesture('quillDrag(${_literal(label)}, $dx, $dy, $held)');

  /// Carries what is named [label] by [dx] and [dy], after resting on it,
  /// and does not let go: what is carried can be looked at, with [picture]
  /// or [see], until [letGo]. Needs featherline 0.6.5 in the app.
  Future<Object?> carry(String label, double dx, double dy) =>
      _gesture('quillDrag(${_literal(label)}, $dx, $dy, true, true)');

  /// Lifts the finger [carry] left down.
  Future<Object?> letGo() => _gesture('quillLetGo()');

  /// A finger takes time: the app answers at once and says how long.
  Future<Object?> _gesture(String expression) async {
    final Object? done;
    try {
      done = await _act(expression);
    } on QuillProblem catch (problem) {
      // An app from before 0.6.1 has no such function to run.
      if (problem.message.contains('could not run') || problem.message.contains('failed in the app')) {
        throw QuillProblem('${problem.message} (Swiping, holding and dragging need featherline 0.6.1 in the app.)');
      }
      rethrow;
    }
    if (done is Map<String, Object?> && done['takes'] is num) {
      await Future<void>.delayed(Duration(milliseconds: (done['takes']! as num).round() + 300));
      await _settle();
    }
    return done;
  }

  /// Types [text] into the field named [label].
  Future<Object?> enter(String label, String text) async {
    final String ask = 'quillEnter(${_literal(label)}, ${_literal(text)})';
    final Object? first = await _act(ask);
    // A field without the keyboard was given it; now it takes the text.
    return first is Map<String, Object?> && first['again'] == true ? _act(ask) : first;
  }

  /// Scrolls the screen: `down` shows what is further down.
  Future<Object?> scroll(String direction) async {
    try {
      return await _act('quillScroll(${_literal(direction)})');
    } on QuillProblem catch (problem) {
      throw QuillProblem(
        'The app could not scroll: ${problem.message} '
        '(An app older than featherline 0.5.6 cannot scroll for Quill at all.)',
      );
    }
  }

  /// Scrolls down, then up, until something named [label] is on screen.
  Future<Object?> scrollTo(String label) async {
    bool onScreen(Object? screen) =>
        screen is List<Object?> &&
        screen.any((Object? one) => one is Map<String, Object?> && '${one['label']}'.contains(label));
    for (final String direction in <String>['down', 'up']) {
      String before = '';
      for (var tries = 0; tries < 40; tries++) {
        final Object? screen = await see();
        if (onScreen(screen)) {
          return <String, Object?>{'ok': true, 'label': label};
        }
        // Nothing moved since the last try: this is the end of the page.
        final String now = jsonEncode(screen);
        if (now == before) {
          break;
        }
        before = now;
        final Object? done = await scroll(direction);
        if (done is Map<String, Object?> && done['ok'] != true) {
          break;
        }
      }
    }
    return <String, Object?>{'ok': false, 'problem': 'Scrolled to both ends and found nothing named "$label".'};
  }

  /// Shows the app as on a phone set to [look]: `dark`, `light`, or
  /// `system` for what the device itself says. Only this run of the app
  /// changes, not the device.
  Future<Object?> look(String look) async {
    final String? value = switch (look) {
      'dark' => 'Brightness.dark',
      'light' => 'Brightness.light',
      'system' => '',
      _ => null,
    };
    if (value == null) {
      throw QuillProblem('The look is dark, light or system, not "$look".');
    }
    try {
      await _service.callServiceExtension(
        'ext.flutter.brightnessOverride',
        isolateId: _isolate,
        args: <String, Object?>{'value': value},
      );
    } on RPCError catch (error) {
      throw QuillProblem('The app could not change its look: ${error.details ?? error.message}');
    }
    await _settle();
    return <String, Object?>{'look': look};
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

  /// Opens Quill's panel inside the app, as two fingers held on its screen
  /// do.
  Future<Object?> panel() async {
    await _evaluate(_navigation, 'quillOpenPanel()');
    await _settle(const Duration(milliseconds: 700));
    return where();
  }

  /// Goes back one screen.
  Future<Object?> back() async {
    await _evaluate(_navigation, 'quillBack()');
    await _settle();
    return where();
  }

  String get _main => _libraries[files.firstWhere((String f) => f.endsWith('/main.dart'), orElse: () => files.first)]!;

  /// Does [doing] to the state called [name], where `it` in [doing] stands
  /// for the state: `it.set(5)`.
  Future<void> _on(String name, String doing) async {
    for (final Named named in await declared()) {
      if (named.name == name) {
        // As written in the file that declares it, so its own types are known.
        await _evaluate(named.libraryId, doing.replaceFirst('it.', '$name.'));
        return;
      }
    }
    // Kept by a screen, or inside an object: reached by its handle.
    await state();
    final String? handle = _handles[name];
    if (handle == null) {
      throw QuillProblem('The app has no state called $name, at the top level of its files or kept by an open screen.');
    }
    await _evaluate(_main, doing, scope: <String, String>{'it': handle});
  }

  /// Sets the state called [name] to the value of [expression], which is
  /// Dart written as it would be in the file that declares the state:
  /// `3`, `'done'`, `Period.month`.
  Future<Map<String, Object?>> set(String name, String expression) async {
    await _on(name, 'it.set($expression)');
    await _settle();
    return state(only: name);
  }

  /// Fetches the resource or list called [name] again.
  Future<Map<String, Object?>> reload(String name) async {
    await _on(name, 'it.reload()');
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

  /// Lets the app finish what a change set off: wakes it, since work Dart
  /// put off waits for the app's next event, then gives it [time].
  Future<void> _settle([Duration time = const Duration(milliseconds: 400)]) async {
    await _evaluate(_core, 'quillWake()');
    await Future<void>.delayed(time);
  }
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
  dart run featherline_check:quill picture [file]   save a picture of the screen (build/quill/screen.png)
  dart run featherline_check:quill tap "<label>"    press a control, then show the screen
  dart run featherline_check:quill enter "<label>" "<text>"
  dart run featherline_check:quill raise "<label>"  or lower: step a stepper or a slider, then show the screen
  dart run featherline_check:quill swipe "<label>" left   or right, up, down: a finger across it
  dart run featherline_check:quill hold "<label>"   a long press
  dart run featherline_check:quill drag "<label>" <dx> <dy>   drag it by so many pixels; drag-held rests on it first
  dart run featherline_check:quill carry "<label>" <dx> <dy>  the same, held, and not let go: look, then let-go
  dart run featherline_check:quill let-go                     lift the finger carry left down
  dart run featherline_check:quill scroll down      or up, left, right: move the screen, then show it
  dart run featherline_check:quill scroll to "<label>"   scroll until something with that name is on screen
  dart run featherline_check:quill look dark        or light, or system: how the app is drawn, for this run only
  dart run featherline_check:quill go <path>        open a screen by its path
  dart run featherline_check:quill back
  dart run featherline_check:quill panel            open Quill's panel inside the app
  dart run featherline_check:quill tab              open Quill in a browser: state, calls and the screen, live
  dart run featherline_check:quill set <name> <dart>     set state: set period Period.month
  dart run featherline_check:quill reload <name>         fetch a resource or list again
  dart run featherline_check:quill run "<dart>"          run Dart in the app's main file

Several at once, which is much faster than starting the tool for each:
  dart run featherline_check:quill tap "Save" + state + calls

Options: --uri <address flutter run printed>   --package <the app's package name>   --json (only the JSON lines)
Each answer ends with a line that starts with FEATHERLINE_QUILL and holds it as JSON.
When a command cannot be done the line holds "ok":false, the commands after it are
not run, and the exit code is 1.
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
      return <String, Object?>{
        'did': _done(await quill.tap(need(1, 'the name of a control'))),
        'screen': await quill.see(),
      };
    case 'raise' || 'lower':
      final String label = need(1, 'the name of a stepper or a slider');
      return <String, Object?>{
        'did': _done(arguments.first == 'raise' ? await quill.raise(label) : await quill.lower(label)),
        'screen': await quill.see(),
      };
    case 'swipe':
      return <String, Object?>{
        'did': _done(await quill.swipe(need(1, 'the name of what to swipe'), need(2, 'left, right, up or down'))),
        'screen': await quill.see(),
      };
    case 'hold':
      return <String, Object?>{
        'did': _done(await quill.hold(need(1, 'the name of what to hold'))),
        'screen': await quill.see(),
      };
    case 'drag' || 'drag-held' || 'carry':
      final double? dx = double.tryParse(need(2, 'how far across, in pixels'));
      final double? dy = double.tryParse(need(3, 'how far down, in pixels'));
      if (dx == null || dy == null) {
        throw const QuillProblem(
          '`drag` takes two numbers: how far across and how far down, as in `drag "Row" 0 120`.',
        );
      }
      final String what = need(1, 'the name of what to drag');
      return <String, Object?>{
        'did': _done(
          arguments.first == 'carry'
              ? await quill.carry(what, dx, dy)
              : await quill.drag(what, dx, dy, held: arguments.first == 'drag-held'),
        ),
        'screen': await quill.see(),
      };
    case 'let-go':
      return <String, Object?>{'did': _done(await quill.letGo()), 'screen': await quill.see()};
    case 'enter':
      return <String, Object?>{
        'did': _done(await quill.enter(need(1, 'the name of a field'), need(2, 'the text to type'))),
        'screen': await quill.see(),
      };
    case 'scroll':
      final String how = need(1, 'down, up, left or right, or `to "<label>"`');
      return <String, Object?>{
        'did': _done(how == 'to' ? await quill.scrollTo(need(2, 'the name to look for')) : await quill.scroll(how)),
        'screen': await quill.see(),
      };
    case 'look':
      return quill.look(need(1, 'dark, light or system'));
    case 'picture':
      return quill.picture(arguments.length > 1 ? arguments[1] : 'build/quill/screen.png');
    case 'go':
      return <String, Object?>{'where': await quill.go(need(1, 'a path')), 'screen': await quill.see()};
    case 'panel':
      return <String, Object?>{'where': await quill.panel(), 'screen': await quill.see()};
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

/// The folder that holds Quill's tab, the page Flutter DevTools shows.
Future<Directory> tabFolder() async {
  final Uri? library = await isolates.Isolate.resolvePackageUri(Uri.parse('package:featherline_check/quill.dart'));
  if (library == null) {
    throw const QuillProblem('Could not find where featherline_check is installed.');
  }
  final folder = Directory.fromUri(library.resolve('../extension/devtools/build/'));
  if (!folder.existsSync()) {
    throw QuillProblem('The tab is not where it should be: ${folder.path}');
  }
  return folder;
}

const Map<String, String> _kinds = <String, String>{
  'html': 'text/html; charset=utf-8',
  'js': 'text/javascript; charset=utf-8',
  'css': 'text/css; charset=utf-8',
};

/// Serves Quill's tab on this computer alone, at a port the system picks,
/// and returns the server. The page works in any browser, without DevTools.
///
/// The page reaches the app at [address] through this server, at `/ws`:
/// the app's own service turns away a browser page that did not come from
/// it, and takes a connection from a program such as this one.
Future<HttpServer> serveTab(Directory folder, String address) async {
  final HttpServer server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  server.listen((HttpRequest request) async {
    if (request.uri.path == '/ws' && WebSocketTransformer.isUpgradeRequest(request)) {
      await _passOn(request, address);
      return;
    }
    final String name = request.uri.path == '/' ? 'index.html' : request.uri.pathSegments.last;
    final file = File('${folder.path}/$name');
    final String? kind = _kinds[name.split('.').last];
    // Only the tab's own files, by name: nothing else of the computer.
    if (request.method != 'GET' || kind == null || request.uri.pathSegments.length > 1 || !file.existsSync()) {
      request.response.statusCode = HttpStatus.notFound;
    } else {
      request.response.headers.set(HttpHeaders.contentTypeHeader, kind);
      request.response.headers.set(HttpHeaders.cacheControlHeader, 'no-store');
      await request.response.addStream(file.openRead());
    }
    await request.response.close();
  });
  return server;
}

/// Joins the page's web socket to the app's, passing every message on in
/// both directions until either side closes.
Future<void> _passOn(HttpRequest request, String address) async {
  // Only the page this server gave out may use it to reach the app.
  final String? origin = request.headers.value('origin');
  if (origin != null && Uri.tryParse(origin)?.host != '127.0.0.1') {
    request.response.statusCode = HttpStatus.forbidden;
    await request.response.close();
    return;
  }
  final WebSocket page = await WebSocketTransformer.upgrade(request);
  final WebSocket app;
  try {
    app = await WebSocket.connect(serviceSocket(address));
  } on Object {
    await page.close(WebSocketStatus.internalServerError, 'The app could not be reached.');
    return;
  }
  page.listen(app.add, onDone: app.close, onError: (Object _) => app.close());
  app.listen(page.add, onDone: page.close, onError: (Object _) => page.close());
}

/// The address of the tab on [server]: the page, told to reach the app
/// through the server itself.
String tabAddress(HttpServer server) =>
    'http://127.0.0.1:${server.port}/?uri=${Uri.encodeQueryComponent('ws://127.0.0.1:${server.port}/ws')}';

/// What a press or a typing did, or a [QuillProblem] when the app could
/// not do it: nothing on screen had that name.
Object? _done(Object? did) {
  if (did is Map<String, Object?> && did['ok'] == false) {
    throw QuillProblem('${did['problem'] ?? 'The app could not do that.'}');
  }
  return did;
}

/// Splits what was typed at each `+` into commands, so one start of the
/// tool can do several things: `tap "Save" + state + calls`.
List<List<String>> splitCommands(List<String> arguments) {
  final commands = <List<String>>[<String>[]];
  for (final String argument in arguments) {
    if (argument == '+') {
      commands.add(<String>[]);
    } else {
      commands.last.add(argument);
    }
  }
  return commands.where((List<String> command) => command.isNotEmpty).toList();
}

/// The answer as lines a person can read.
String describeAnswer(Object? answer) => const JsonEncoder.withIndent('  ').convert(answer);

/// What to say when files were changed after the app last loaded its code.
String staleWarning(List<String> changed) =>
    'The app is running older code than what is on disk: ${changed.take(5).join(', ')}'
    '${changed.length > 5 ? ' and ${changed.length - 5} more' : ''} changed after it last loaded. '
    'Hot reload, and read the output of `flutter run`: a reload that does not compile leaves the old code running.';

/// The line an agent reads: `FEATHERLINE_QUILL` and the answer as JSON.
/// With [changed] not empty, the line also warns that the app runs older
/// code than what is on disk.
String quillReport(Object? answer, {bool ok = true, List<String> changed = const <String>[]}) =>
    'FEATHERLINE_QUILL ${jsonEncode(<String, Object?>{
      'ok': ok,
      ...(answer is Map<String, Object?> ? answer : <String, Object?>{'answer': answer}),
      if (changed.isNotEmpty) 'warning': staleWarning(changed),
      if (changed.isNotEmpty) 'changedSinceLoaded': changed,
    })}';
