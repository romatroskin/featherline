/// What Quill, the inspector, asks of a running app.
///
/// Quill connects to an app started with `flutter run` and calls these
/// functions through the Dart VM's service, which exists only in debug
/// builds. Nothing here is part of the public API, and an app never calls
/// it.
library;

import 'dart:async';
import 'dart:convert';

import 'api.dart';
import 'form.dart';
import 'keyed.dart';
import 'outbox.dart';
import 'paged.dart';
import 'quill_shapes.dart';
import 'reactive.dart';
import 'resource.dart';
import 'scope.dart';
import 'storage.dart';

/// One call to a server, as Quill lists it.
class QuillCall {
  QuillCall._(this.method, this.url) : started = DateTime.now();

  /// The HTTP method.
  final String method;

  /// The whole address.
  final String url;

  /// When the call was sent.
  final DateTime started;

  /// The status of the answer, once there is one.
  int? status;

  /// What the call failed with, when it failed.
  String? error;

  /// How long the answer took, once it is in.
  Duration? took;

  /// Notes the answer.
  void done(int answered) {
    status = answered;
    took = DateTime.now().difference(started);
    _callsChanged();
  }

  /// Notes the failure. A status noted before it, when the server answered
  /// and the answer was a refusal, stays.
  void failed(Object problem) {
    error = _short('$problem', 300);
    took = DateTime.now().difference(started);
    _callsChanged();
  }

  Map<String, Object?> _json() => <String, Object?>{
    'method': method,
    'url': url,
    'at': started.toIso8601String(),
    'status': status,
    'error': error,
    'ms': took?.inMilliseconds,
    'waiting': status == null && error == null,
  };
}

/// Changes whenever a call is noted, answered or forgotten, so that Quill's
/// panel inside the app follows the list.
final Cell<int> quillCallsChanged = Cell<int>(0);

void _callsChanged() => quillCallsChanged.set(quillCallsChanged.peek() + 1);

/// The calls noted so far, oldest first.
List<QuillCall> get quillCallList => List<QuillCall>.unmodifiable(_calls);

/// Whether a name says its value is not for showing: a token, a password.
bool quillIsPrivate(String name) => RegExp('password|passcode|secret|token(?!s)', caseSensitive: false).hasMatch(name);

/// The most calls remembered.
const int _callLimit = 50;
final List<QuillCall> _calls = <QuillCall>[];

/// Starts a note about a call, the oldest note giving way to it. The api
/// client calls this in debug builds only.
QuillCall quillNoteCall(String method, String url) {
  final call = QuillCall._(method, url);
  _calls.add(call);
  if (_calls.length > _callLimit) {
    _calls.removeAt(0);
  }
  _callsChanged();
  return call;
}

/// The recent server calls as JSON, oldest first.
String quillCalls() => jsonEncode(<Object?>[for (final QuillCall call in _calls) call._json()]);

/// Forgets the calls noted so far.
String quillClearCalls() {
  _calls.clear();
  _callsChanged();
  return '[]';
}

DateTime? _codeLoadedAt;

/// Notes that the app has just loaded its code: at its start, and after
/// each hot reload that went through. The app's root widget calls this.
void quillCodeLoaded() => _codeLoadedAt = DateTime.now();

/// When the app last loaded its code, as JSON: a time, or null when it
/// never said. A file edited after this is not in the running app, which
/// is how Quill notices a hot reload that did not compile.
String quillLoadedAt() => jsonEncode(_codeLoadedAt?.toUtc().toIso8601String());

/// Gets the app going again after Quill changed something in it. Work that
/// Dart puts off to "right after this" (a fetch that a changed value sets
/// off, for one) waits for the app's next event, and an app nobody is
/// touching may not have one for a while. This is that event.
String quillWake() {
  Timer.run(() {});
  return 'true';
}

/// One thing an app keeps (state, a resource, a form) as JSON, or `null`
/// in JSON for anything else. Reads without subscribing and without
/// starting a fetch.
String quillDescribe(Object? thing) => jsonEncode(untracked(() => quillInspect(thing)));

/// [quillDescribe] for many things in one go, as a JSON list in the same
/// order. Asking once is much faster than asking for each.
String quillDescribeAll(List<Object?> things) =>
    jsonEncode(untracked(() => <Object?>[for (final Object? thing in things) quillInspect(thing)]));

/// What [quillDescribe] writes, before it is written.
Map<String, Object?>? quillInspect(Object? thing) => switch (thing) {
  final Field<Object?> field => <String, Object?>{
    'kind': 'field',
    'value': quillValue(field.peek()),
    'error': field.error,
  },
  // A secret is never written out: only whether there is one.
  final Stored<Object?> secret when secret.isSecret => <String, Object?>{
    'kind': 'secret',
    'key': secret.key,
    'set': switch (secret.peek()) {
      null || '' => false,
      _ => true,
    },
  },
  final Stored<Object?> stored => <String, Object?>{
    'kind': 'stored',
    'key': stored.key,
    'value': quillValue(stored.peek()),
  },
  final Cell<Object?> cell => <String, Object?>{'kind': 'state', 'value': quillValue(cell.peek())},
  final Computed<Object?> computed => <String, Object?>{'kind': 'computed', ..._tried(computed.peek)},
  final Resource<Object?> resource => <String, Object?>{
    'kind': 'resource',
    ..._async(resource.peek()),
    if (resource.cache != null) 'cache': resource.cache,
  },
  final Paged<Object?, Object?> list => <String, Object?>{
    'kind': 'paged',
    ..._async(list.peek()),
    'hasMore': list.hasMore,
    if (list.cache != null) 'cache': list.cache,
  },
  final Resources<Object, Object?> family => <String, Object?>{'kind': 'resources', 'kept': family.length},
  final FormGroup form => <String, Object?>{'kind': 'form', 'valid': form.isValid},
  final Scope<Object> scope => <String, Object?>{'kind': 'scope', 'name': scope.name, 'open': scope.isOpen},
  final Api api => <String, Object?>{'kind': 'api', 'base': api.base},
  final Outbox box => <String, Object?>{'kind': 'outbox', 'waiting': box.waiting},
  _ => null,
};

Map<String, Object?> _tried(Object? Function() read) {
  try {
    return <String, Object?>{'value': quillValue(read())};
  } on Object catch (error) {
    return <String, Object?>{'error': _short('$error', 300)};
  }
}

Map<String, Object?> _async(Async<Object?> state) => <String, Object?>{
  'status': switch (state) {
    Loading<Object?>() => 'loading',
    Ready<Object?>() => 'ready',
    Failed<Object?>() => 'failed',
  },
  if (state case Failed<Object?>(:final Object error)) 'error': _short('$error', 300),
  if (state.hasData) 'data': quillValue(state.data),
};

/// A value in a form JSON can hold and a person can read: long lists and
/// texts are cut, and an object JSON does not know is written as its
/// `toString()`.
Object? quillValue(Object? value, [int depth = 0]) => switch (value) {
  null || bool() || num() => value,
  final String text => _short(text, 400),
  final Enum choice => choice.name,
  final DateTime moment => moment.toIso8601String(),
  final Duration span => span.toString(),
  _ when depth >= 4 => _short('$value', 120),
  final Map<Object?, Object?> map => <String, Object?>{
    for (final MapEntry<Object?, Object?> entry in map.entries.take(_most))
      '${entry.key}': quillValue(entry.value, depth + 1),
    if (map.length > _most) '…': '${map.length - _most} more',
  },
  final Iterable<Object?> items => _list(items, depth),
  _ => _shaped(value, depth),
};

/// A value of the app's own type: through its shape when it has one, so its
/// fields can be read, otherwise as its `toString()`.
Object? _shaped(Object value, int depth) {
  for (final Object? Function(Object? value) write in quillShapeWriters) {
    try {
      final Object? written = write(value);
      if (!identical(written, quillNoShape)) {
        return quillValue(written, depth + 1);
      }
    } on Object {
      // A shape that cannot write this value says nothing about it.
    }
  }
  return _short('$value', 400);
}

/// The most items of a list or map written out.
const int _most = 20;

List<Object?> _list(Iterable<Object?> items, int depth) {
  final List<Object?> all = items.toList();
  return <Object?>[
    for (final Object? item in all.take(_most)) quillValue(item, depth + 1),
    if (all.length > _most) '… ${all.length - _most} more',
  ];
}

String _short(String text, int most) => text.length <= most ? text : '${text.substring(0, most)}…';
