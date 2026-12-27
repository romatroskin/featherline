/// Reactive values. Pure Dart: no Flutter imports.
///
/// * [state] holds a value.
/// * [computed] derives a value from others and caches it.
/// * [effect] runs a function again whenever what it read changes.
library;

/// Anything that can be read reactively. Calling it (`count()`) reads the
/// value and subscribes whoever is currently tracking.
abstract interface class Readable<T> {
  /// Reads the value and subscribes the current tracker.
  T call();

  /// Reads the value without subscribing.
  T peek();
}

_Observer? _current;
int _batchDepth = 0;
bool _flushing = false;
final List<Effect> _pending = <Effect>[];
Map<Cell<Object?>, void Function()>? _journal;

abstract class _Source {
  final Set<_Observer> _observers = <_Observer>{};

  void _track() {
    final _Observer? observer = _current;
    if (observer != null) {
      _observers.add(observer);
      observer._sources.add(this);
    }
  }

  void _notify() {
    if (_observers.isEmpty) {
      return;
    }
    for (final _Observer observer in _observers.toList(growable: false)) {
      observer._invalidate();
    }
  }
}

mixin _Observer {
  final Set<_Source> _sources = <_Source>{};

  void _invalidate();

  void _unsubscribe() {
    for (final _Source source in _sources) {
      source._observers.remove(this);
    }
    _sources.clear();
  }

  R _run<R>(R Function() body) {
    _unsubscribe();
    final _Observer? previous = _current;
    _current = this;
    try {
      return body();
    } finally {
      _current = previous;
    }
  }
}

void _flush() {
  if (_batchDepth > 0 || _flushing) {
    return;
  }
  _flushing = true;
  try {
    var rounds = 0;
    while (_pending.isNotEmpty) {
      if (++rounds > 1000) {
        _pending.clear();
        throw StateError(
          'An effect keeps changing state that it also reads. '
          'Use peek() for the read, or move the write out of the effect.',
        );
      }
      final Effect next = _pending.removeAt(0);
      next._scheduled = false;
      next._execute();
    }
  } finally {
    _flushing = false;
  }
}

/// A mutable reactive value. Create one with [state].
class Cell<T> extends _Source implements Readable<T> {
  /// A cell that starts at [value]. Usually made with `state`.
  Cell(T value) : _value = value, _start = value;

  T _value;
  final T _start;

  /// Puts back the value this state was created with.
  void reset() => set(_start);

  @override
  T call() {
    _track();
    return _value;
  }

  @override
  T peek() => _value;

  /// Same as calling the cell: reads and subscribes.
  T get value => call();

  /// Replaces the value. Does nothing when the new value equals the old one.
  set value(T next) => set(next);

  /// Replaces the value. Does nothing when the new value equals the old one.
  void set(T next) {
    if (identical(next, _value) || next == _value) {
      return;
    }
    final Map<Cell<Object?>, void Function()>? journal = _journal;
    if (journal != null && !journal.containsKey(this)) {
      final T before = _value;
      journal[this] = () {
        _value = before;
        _notify();
      };
    }
    _value = next;
    _notify();
    _flush();
  }

  /// Replaces the value with the result of [change] applied to the old one.
  void update(T Function(T current) change) => set(change(_value));

  @override
  String toString() => 'state($_value)';
}

/// A cached value derived from other reactive values. Create one with
/// [computed].
class Computed<T> extends _Source with _Observer implements Readable<T> {
  /// A value worked out by the given function. Usually made with `computed`.
  Computed(this._compute);

  final T Function() _compute;
  late T _value;
  bool _dirty = true;
  bool _computing = false;

  @override
  T call() {
    _track();
    return _read();
  }

  @override
  T peek() => _read();

  T _read() {
    if (_dirty) {
      if (_computing) {
        throw StateError('A computed value depends on itself.');
      }
      _computing = true;
      try {
        _value = _run(_compute);
        _dirty = false;
      } finally {
        _computing = false;
      }
    }
    return _value;
  }

  @override
  void _invalidate() {
    if (!_dirty) {
      _dirty = true;
      _notify();
    }
  }

  @override
  String toString() => 'computed(${_dirty ? '?' : _value})';
}

/// A function that re-runs when what it read changes. Create one with
/// [effect].
/// Something that holds on to work or subscriptions until told to let go.
/// `keep` calls [dispose] on what it kept when the screen or component goes
/// away, so a class of your own that owns resources can implement this.
abstract interface class Disposable {
  /// Lets go of what this holds. Called once, when the owner goes away.
  void dispose();
}

/// Work that runs now and again whenever something it read has changed.
/// Made with `effect`; stop it with [dispose].
class Effect with _Observer implements Disposable {
  Effect._(this._body);

  final void Function() _body;
  bool _scheduled = false;
  bool _disposed = false;

  void _execute() {
    if (!_disposed) {
      _run(_body);
    }
  }

  @override
  void _invalidate() {
    if (_disposed || _scheduled) {
      return;
    }
    _scheduled = true;
    _pending.add(this);
  }

  /// Stops the effect. Safe to call more than once.
  void dispose() {
    _disposed = true;
    _unsubscribe();
  }
}

/// Follows what a function reads and reports when any of it changes.
///
/// This is the hook the UI layer uses: build inside [track], rebuild when
/// [onChange] fires. [onChange] fires at most once per [track] call.
class Tracker with _Observer {
  /// A tracker that calls [onChange] when something read inside `track` has
  /// changed.
  Tracker(this.onChange);

  /// Called, at most once per `track`, when something that was read changed.
  final void Function() onChange;
  bool _fired = false;
  bool _disposed = false;

  /// Runs [body], remembering every reactive value it reads.
  R track<R>(R Function() body) {
    _fired = false;
    return _run(body);
  }

  @override
  void _invalidate() {
    if (_disposed || _fired) {
      return;
    }
    _fired = true;
    onChange();
  }

  /// Stops following. [onChange] is not called again.
  void dispose() {
    _disposed = true;
    _unsubscribe();
  }
}

/// Creates a reactive value.
///
/// ```dart
/// final count = state(0);
/// count();          // read
/// count.set(1);     // write
/// count.update((n) => n + 1);
/// ```
Cell<T> state<T>(T initial) => Cell<T>(initial);

/// Creates a value derived from other reactive values. It is recomputed
/// lazily, only when something it read has changed.
Computed<T> computed<T>(T Function() compute) => Computed<T>(compute);

/// Runs [body] now and again whenever a value it read changes.
Effect effect(void Function() body) {
  final effect = Effect._(body);
  effect._execute();
  return effect;
}

/// Groups several writes so that effects and the UI update once at the end.
R batch<R>(R Function() body) {
  _batchDepth++;
  try {
    return body();
  } finally {
    _batchDepth--;
    _flush();
  }
}

/// A record of every state change made while it is open, so that all of it
/// can be undone at once. The check tool wraps each case in one, which keeps
/// what a case types, taps or loads from leaking into the next case.
class Journal {
  Journal._(this._previous);

  final Map<Cell<Object?>, void Function()>? _previous;
  final Map<Cell<Object?>, void Function()> _undo = <Cell<Object?>, void Function()>{};
  bool _open = true;

  /// Puts every changed value back to what it was when the journal was
  /// opened, and closes the journal. Safe to call more than once.
  void rollback() {
    if (!_open) {
      return;
    }
    _open = false;
    _journal = _previous;
    batch(() {
      for (final void Function() undo in _undo.values) {
        undo();
      }
    });
  }
}

/// Whether a [Journal] is open, which means changes are being made for a
/// preview or a check and will be undone.
bool get isJournaling => _journal != null;

/// Starts recording state changes. Call [Journal.rollback] to undo them.
Journal openJournal() {
  final journal = Journal._(_journal);
  _journal = journal._undo;
  return journal;
}

/// Runs [body] without subscribing to anything it reads.
R untracked<R>(R Function() body) {
  final _Observer? previous = _current;
  _current = null;
  try {
    return body();
  } finally {
    _current = previous;
  }
}
