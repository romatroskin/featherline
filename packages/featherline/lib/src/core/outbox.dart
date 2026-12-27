/// Writes that wait for a connection. Pure Dart: no Flutter imports.
library;

import 'dart:async';

import 'reactive.dart';
import 'shape.dart';
import 'storage.dart';

/// Thrown by a send function to say the server refused the write and that
/// trying again cannot help. The write is set aside in [Outbox.failed]
/// instead of being retried.
class Rejected implements Exception {
  /// A write refused for good, with the server's [reason] when it gave one.
  const Rejected([this.reason]);

  /// Why it was refused, to show the user.
  final Object? reason;

  @override
  String toString() => 'Rejected${reason == null ? '' : ': $reason'}';
}

/// A write the server refused. See [Outbox.failed].
class const FailedWrite(
  // ignore: public_member_api_docs, the class comment is the constructor's too
  /// What identifies this write in the outbox, to retry or discard it.
  final int id,

  /// The name the kind of write was given in `queued`.
  final String name,

  /// What was to be sent.
  final Object? value,

  /// Why the server refused it, as a sentence.
  final String error,
);

/// A kind of write that is kept until it has been sent. Create one with
/// [queued]; call it like a function.
class Queued<T> {
  Queued._(this.name, this._send, this._toJson, this._fromJson, this._rejectIf, this._onRejected, this._about);

  /// The name the writes are saved under.
  final String name;

  final Future<void> Function(T value) _send;
  final Object? Function(T value) _toJson;
  final T Function(Object? json) _fromJson;
  final bool Function(Object error)? _rejectIf;
  final void Function(T value, Object error)? _onRejected;
  final Object? Function(T value)? _about;

  /// Queues [value] and tries to send it at once. If sending fails, the
  /// write stays queued, also across restarts, and is tried again later.
  void call(T value) => outbox._add(name, _toJson(value), about: _about == null ? null : '${_about(value)}');

  /// The values still waiting to be sent, oldest first.
  List<T> get pending => <T>[
    for (final Map<String, Object?> entry in outbox._waiting())
      if (entry['name'] == name) _fromJson(entry['value']),
  ];

  /// Forgets every write of this kind that is waiting or was refused,
  /// without sending it.
  void clear() => outbox._forget(name);

  Future<void> _sendJson(Object? json) => _send(_fromJson(json));
}

List<Map<String, Object?>> _entries(Object? json) => <Map<String, Object?>>[
  for (final Object? entry in json as List<Object?>) (entry! as Map<Object?, Object?>).cast<String, Object?>(),
];

/// Every write that is waiting to be sent, in the order it was made. There
/// is one, [outbox].
class Outbox {
  Outbox._();

  final Map<String, Queued<Object?>> _kinds = <String, Queued<Object?>>{};
  final List<void Function()> _onDrained = <void Function()>[];
  late final Stored<List<Map<String, Object?>>> _queue = stored(
    '_outbox',
    const <Map<String, Object?>>[],
    fromJson: _entries,
  );
  late final Stored<List<Map<String, Object?>>> _refused = stored(
    '_outbox.failed',
    const <Map<String, Object?>>[],
    fromJson: _entries,
  );
  final Cell<bool> _stalled = Cell<bool>(false);
  final Cell<Object?> _lastError = Cell<Object?>(null);

  bool _flushing = false;
  Timer? _timer;
  int _failuresInARow = 0;

  /// The wait before a failed write is tried again. It doubles after each
  /// failure in a row, up to a minute. Null turns the timer off, so writes
  /// are retried only by [flush], which the app root calls when the app
  /// starts and when it returns to the front.
  Duration? retryDelay = const Duration(seconds: 2);

  List<Map<String, Object?>> _waiting() => _queue();

  /// How many writes are waiting to be sent.
  int get waiting => _queue().length;

  /// Whether anything is waiting. Does not subscribe.
  bool get hasPending => _queue.peek().isNotEmpty;

  /// Whether the last attempt to send failed, which usually means there is
  /// no connection. The write is kept and tried again.
  bool get stalled => _stalled();

  /// What went wrong on the last failed attempt, or null.
  Object? get lastError => _lastError();

  /// Writes the server refused. They are not retried by themselves: show
  /// them to the user, then [retry] or [discard] each.
  List<FailedWrite> get failed => <FailedWrite>[
    for (final Map<String, Object?> e in _refused())
      FailedWrite(e['id']! as int, e['name']! as String, e['value'], e['error']! as String),
  ];

  /// Puts a refused write back at the end of the queue.
  void retry(FailedWrite write) {
    _refused.set(<Map<String, Object?>>[
      for (final Map<String, Object?> e in _refused.peek())
        if (e['id'] != write.id) e,
    ]);
    _add(write.name, write.value);
  }

  /// Drops a refused write for good.
  void discard(FailedWrite write) => _refused.set(<Map<String, Object?>>[
    for (final Map<String, Object?> e in _refused.peek())
      if (e['id'] != write.id) e,
  ]);

  /// Calls [callback] each time the last waiting write has been sent.
  void onDrained(void Function() callback) => _onDrained.add(callback);

  int _nextId() {
    var top = 0;
    for (final Map<String, Object?> e in <Map<String, Object?>>[..._queue.peek(), ..._refused.peek()]) {
      final int id = e['id']! as int;
      top = id > top ? id : top;
    }
    return top + 1;
  }

  void _add(String name, Object? value, {String? about}) {
    // An example or a check is running: nothing may leave the device.
    if (isJournaling) {
      return;
    }
    _queue.set(<Map<String, Object?>>[
      for (final Map<String, Object?> waiting in _queue.peek())
        // A newer write about the same thing takes the place of one still
        // waiting: only the last has to reach the server.
        if (about == null || waiting['name'] != name || waiting['about'] != about) waiting,
      <String, Object?>{'id': _nextId(), 'name': name, 'value': value, 'about': ?about},
    ]);
    flush();
  }

  void _forget(String name) {
    if (isJournaling) {
      return;
    }
    _queue.set(<Map<String, Object?>>[
      for (final Map<String, Object?> e in _queue.peek())
        if (e['name'] != name) e,
    ]);
    _refused.set(<Map<String, Object?>>[
      for (final Map<String, Object?> e in _refused.peek())
        if (e['name'] != name) e,
    ]);
  }

  void _remove(int id) => _queue.set(<Map<String, Object?>>[
    for (final Map<String, Object?> e in _queue.peek())
      if (e['id'] != id) e,
  ]);

  /// Tries to send everything that is waiting, in order. Stops at the first
  /// write that cannot be sent and tries again later.
  Future<void> flush() async {
    if (_flushing || isJournaling) {
      return;
    }
    _flushing = true;
    _timer?.cancel();
    _timer = null;
    var sent = 0;
    try {
      while (true) {
        // A write whose kind has not been declared yet in this run waits
        // until the code that declares it has run.
        final Map<String, Object?>? entry = _queue.peek().where((e) => _kinds.containsKey(e['name'])).firstOrNull;
        if (entry == null) {
          break;
        }
        final Queued<Object?> kind = _kinds[entry['name']]!;
        final int id = entry['id']! as int;
        try {
          await kind._sendJson(entry['value']);
        } catch (error) {
          if (error is Rejected || (kind._rejectIf?.call(error) ?? false)) {
            _remove(id);
            _refused.set(<Map<String, Object?>>[
              ..._refused.peek(),
              <String, Object?>{...entry, 'error': '${error is Rejected ? error.reason ?? error : error}'},
            ]);
            // What the app showed ahead of the answer is now wrong; let it
            // put that right. A fault there must not stop the other writes.
            try {
              kind._onRejected?.call(entry['value'], error);
            } catch (_) {}
            continue;
          }
          _failuresInARow++;
          batch(() {
            _stalled.set(true);
            _lastError.set(error);
          });
          final Duration? delay = retryDelay;
          if (delay != null) {
            final int factor = 1 << (_failuresInARow - 1).clamp(0, 5);
            final Duration wait = delay * factor;
            _timer = Timer(wait > const Duration(minutes: 1) ? const Duration(minutes: 1) : wait, flush);
          }
          return;
        }
        _remove(id);
        sent++;
        _failuresInARow = 0;
        batch(() {
          _stalled.set(false);
          _lastError.set(null);
        });
      }
    } finally {
      _flushing = false;
    }
    if (sent > 0 && _queue.peek().isEmpty) {
      for (final void Function() callback in _onDrained) {
        callback();
      }
    }
  }

  /// Stops the retry timer and forgets every waiting and refused write.
  /// For tests.
  void reset() {
    _timer?.cancel();
    _timer = null;
    _failuresInARow = 0;
    _queue.clear();
    _refused.clear();
    _stalled.set(false);
    _lastError.set(null);
  }
}

/// Every write that is waiting to be sent.
///
/// ```dart
/// if (outbox.waiting > 0) Text('${outbox.waiting} changes waiting to sync')
/// ```
final Outbox outbox = Outbox._();

/// Declares a kind of write that survives a lost connection.
///
/// ```dart
/// final addTodo = queued(
///   'addTodo',
///   (Todo todo) => api.post('/todos', todo.toJson()),
///   toJson: (todo) => todo.toJson(),
///   fromJson: Todo.fromJson,
/// );
///
/// todos.mutate((all) => [...all, todo]);   // show it now
/// addTodo(todo);                           // send it now or when possible
/// ```
///
/// A write that fails stays queued, also across restarts, and is sent
/// again later in the order the writes were made. Throw [Rejected] from
/// [send], or answer true from [rejectIf], when the server refused the
/// write and trying again cannot help; it then moves to [Outbox.failed].
///
/// A refused write was usually shown to the user before the server
/// answered. [onRejected] is called with it and the error when it is set
/// aside, so the app can put back what it showed:
///
/// ```dart
/// final setDone = queued('setDone', api.setDone, shape: doneChangeShape,
///   onRejected: (change, error) => todos.reload());
/// ```
///
/// When only the latest of several writes matters, [about] says what a
/// write is about. A new write then takes the place of one of the same
/// kind, about the same thing, that is still waiting:
///
/// ```dart
/// final setStar = queued('setStar', api.setStarred, shape: starChangeShape,
///   about: (change) => change.repo);   // star, unstar, star: one request
/// ```
///
/// Text, numbers, booleans and null need no [shape]. Other types pass
/// their [shape], or [toJson] and [fromJson] written by hand.
Queued<T> queued<T>(
  String name,
  Future<void> Function(T value) send, {
  Shape<T>? shape,
  Object? Function(T value)? toJson,
  T Function(Object? json)? fromJson,
  bool Function(Object error)? rejectIf,
  void Function(T value, Object error)? onRejected,
  Object? Function(T value)? about,
}) => queuedWrite<T>(
  name,
  send,
  shape: shape,
  toJson: toJson,
  fromJson: fromJson,
  rejectIf: rejectIf,
  onRejected: onRejected,
  about: about,
);

/// The function behind [queued], for code where that name is taken.
Queued<T> queuedWrite<T>(
  String name,
  Future<void> Function(T value) send, {
  Shape<T>? shape,
  Object? Function(T value)? toJson,
  T Function(Object? json)? fromJson,
  bool Function(Object error)? rejectIf,
  void Function(T value, Object error)? onRejected,
  Object? Function(T value)? about,
}) {
  toJson ??= shape?.toJson;
  fromJson ??= shape?.fromJson;
  if (outbox._kinds.containsKey(name)) {
    throw StateError('A queued write named "$name" already exists; each kind needs its own name.');
  }
  final kind = Queued<T>._(
    name,
    send,
    toJson ?? (T value) => value,
    fromJson ?? (Object? json) => json as T,
    rejectIf,
    onRejected,
    about,
  );
  outbox._kinds[name] = Queued<Object?>._(
    name,
    (Object? value) => send(value as T),
    (Object? value) => value,
    (Object? json) => kind._fromJson(json),
    rejectIf,
    onRejected == null ? null : (Object? json, Object error) => onRejected(kind._fromJson(json), error),
    null,
  );
  // Writes of this kind may be waiting from an earlier run.
  scheduleMicrotask(outbox.flush);
  return kind;
}
