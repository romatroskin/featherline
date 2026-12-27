/// Async data as a reactive value. Pure Dart: no Flutter imports.
library;

import 'dart:async';

import 'outbox.dart';
import 'reactive.dart';
import 'shape.dart';
import 'storage.dart';

/// The state of something asynchronous: [Loading], [Ready] or [Failed].
///
/// [Loading] and [Failed] keep the last good value in [data] when there is
/// one, so the UI can keep showing it during a refresh.
sealed class Async<T> {
  const Async();

  /// Whether a value is available (possibly an older one).
  bool get hasData;

  /// The value, or null when [hasData] is false.
  T? get data;

  /// Whether a fetch is under way.
  bool get isLoading => this is Loading<T>;

  /// The error of a [Failed] state, otherwise null.
  Object? get error => null;
}

/// A fetch is under way. With [Loading.keeping], an older value stays
/// available in [data] meanwhile.
final class Loading<T> extends Async<T> {
  /// Loading with nothing to show yet.
  const Loading() : data = null, hasData = false;

  /// Loading again while [data], the value from before, stays on screen.
  const Loading.keeping(T this.data) : hasData = true;

  @override
  final T? data;
  @override
  final bool hasData;

  @override
  String toString() => hasData ? 'Loading(keeping $data)' : 'Loading()';
}

/// The fetch succeeded and [value] is the result.
final class Ready<T> extends Async<T> {
  /// A state holding [value].
  const Ready(this.value);

  /// The result of the fetch.
  final T value;

  @override
  T? get data => value;
  @override
  bool get hasData => true;

  @override
  String toString() => 'Ready($value)';
}

/// The fetch failed with [error]. With [Failed.keeping], an older value
/// stays available in [data].
final class Failed<T> extends Async<T> {
  /// A failure with nothing to show.
  const Failed(this.error, [this.stackTrace]) : data = null, hasData = false;

  /// A failure while [data], the value from before, stays on screen.
  const Failed.keeping(this.error, this.stackTrace, T this.data) : hasData = true;

  @override
  final Object error;

  /// Where the error was thrown, when known.
  final StackTrace? stackTrace;
  @override
  final T? data;
  @override
  final bool hasData;

  @override
  String toString() => 'Failed($error)';
}

/// A temporary replacement of a reactive value, used by screen examples and
/// tests. [apply] installs it and [restore] puts the real value back.
class Override {
  /// A replacement put in place by [apply] and taken out by [restore].
  const Override({required this.apply, required this.restore});

  /// Puts the replacement in place.
  final void Function() apply;

  /// Puts back what was there before.
  final void Function() restore;
}

/// Example and test support for plain state.
extension CellOverride<T> on Cell<T> {
  /// Shows [value] while an example or test is active.
  Override withValue(T value) {
    late T saved;
    return Override(
      apply: () {
        saved = peek();
        set(value);
      },
      restore: () => set(saved),
    );
  }
}

/// Async data with loading, error, retry and refresh built in. Create one
/// with [resource].
class Resource<T> implements Readable<Async<T>>, Disposable {
  /// A resource that loads through the given function. Usually made with
  /// `resource` or `session.resource`.
  Resource(
    this._fetch, {
    this.retries = 0,
    this.retryDelay = const Duration(milliseconds: 400),
    this.staleAfter,
    this.cache,
    this.when,
    Object? Function(T value)? toJson,
    T Function(Object? json)? fromJson,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now,
       _toJson = toJson ?? ((T value) => value),
       _fromJson = fromJson ?? ((Object? json) => json as T);

  /// When set, the last value is kept on the device under this name. The
  /// next start shows it at once while fresh data loads, and keeps showing
  /// it if loading fails, so the screen works without a connection.
  final String? cache;

  /// When given, nothing is fetched while it answers false. It is tracked,
  /// so fetching starts by itself when it turns true.
  final bool Function()? when;

  final Object? Function(T value) _toJson;
  final T Function(Object? json) _fromJson;
  late final Stored<Object?>? _cached = cache == null ? null : stored<Object?>('cache.$cache', null);
  static bool _reloadsOnDrain = false;
  static final Set<Resource<Object?>> _cachedResources = <Resource<Object?>>{};

  final Future<T> Function() _fetch;

  /// How many times a failed fetch is tried again before reporting [Failed].
  final int retries;

  /// The wait before the first retry. Each further retry waits this much
  /// longer than the one before.
  final Duration retryDelay;

  /// When set, reading a value older than this refreshes it in the
  /// background while the old value stays visible.
  final Duration? staleAfter;

  final DateTime Function() _now;
  final Cell<Async<T>> _state = Cell<Async<T>>(Loading<T>());
  final Cell<int> _reloadTick = Cell<int>(0);

  Effect? _effect;
  int _generation = 0;
  Future<void>? _inFlight;
  DateTime? _fetchedAt;
  bool _overridden = false;
  bool _staleCheckQueued = false;

  /// Reads the current state. The first read starts the fetch.
  @override
  Async<T> call() {
    _ensureStarted();
    _refreshIfStale();
    return _state();
  }

  @override
  Async<T> peek() => _state.peek();

  /// The value if there is one. Subscribes like [call].
  T? get data => call().data;

  /// Whether a fetch is running. Subscribes like [call].
  bool get isLoading => call().isLoading;

  /// The error of the last fetch, if it failed. Subscribes like [call].
  Object? get error => call().error;

  void _ensureStarted() {
    if (_effect != null || _overridden) {
      return;
    }
    _restore();
    // The fetch runs inside an effect, so any state the fetch function reads
    // before its first await becomes a dependency: change it and the
    // resource fetches again.
    _effect = effect(() {
      _reloadTick();
      if (when?.call() ?? true) {
        _start();
      }
    });
  }

  /// Shows the value kept from an earlier run while the first fetch runs.
  void _restore() {
    final Stored<Object?>? cached = _cached;
    if (cached == null) {
      return;
    }
    _cachedResources.add(this);
    if (!_reloadsOnDrain) {
      _reloadsOnDrain = true;
      // Once every waiting write has been sent, the server has the whole
      // picture again, so fetch it.
      outbox.onDrained(() {
        for (final Resource<Object?> resource in _cachedResources) {
          resource.reload();
        }
      });
    }
    final Object? kept = cached.peek();
    if (kept is Map && kept.containsKey('v') && _state.peek() is Loading<T> && !_state.peek().hasData) {
      try {
        _state.set(Loading<T>.keeping(_fromJson(kept['v'])));
      } catch (_) {
        // Kept by an older version in a shape this one cannot read.
      }
    }
  }

  void _keep(T value) {
    try {
      _cached?.set(<String, Object?>{'v': _toJson(value)});
    } catch (_) {
      // A value that cannot be kept is still shown; it is only not cached.
    }
  }

  void _refreshIfStale() {
    final Duration? limit = staleAfter;
    final DateTime? fetchedAt = _fetchedAt;
    if (limit == null || fetchedAt == null || _inFlight != null || _overridden || _staleCheckQueued) {
      return;
    }
    if (_now().difference(fetchedAt) > limit) {
      // Deferred so that reading a resource never writes state mid-build.
      _staleCheckQueued = true;
      scheduleMicrotask(() {
        _staleCheckQueued = false;
        reload();
      });
    }
  }

  void _start() {
    final int generation = ++_generation;
    final Async<T> current = _state.peek();
    if (current is! Loading<T>) {
      _state.set(current.hasData ? Loading<T>.keeping(current.data as T) : Loading<T>());
    }
    final Future<T> first = Future<T>.sync(_fetch);
    _inFlight = _settle(generation, first, 0);
  }

  Future<void> _settle(int generation, Future<T> pending, int attempt) async {
    final T value;
    try {
      value = await pending;
    } catch (error, stackTrace) {
      if (generation != _generation) {
        return;
      }
      if (attempt < retries) {
        await Future<void>.delayed(retryDelay * (attempt + 1));
        if (generation != _generation) {
          return;
        }
        return _settle(generation, Future<T>.sync(() => untracked(_fetch)), attempt + 1);
      }
      _inFlight = null;
      final Async<T> current = _state.peek();
      _state.set(
        current.hasData ? Failed<T>.keeping(error, stackTrace, current.data as T) : Failed<T>(error, stackTrace),
      );
      return;
    }
    if (generation != _generation) {
      return;
    }
    _fetchedAt = _now();
    _inFlight = null;
    final Async<T> current = _state.peek();
    if (cache != null && outbox.hasPending && current.hasData) {
      // Changes made on this device are still waiting to be sent, and the
      // server's answer does not include them yet. Keep what the user sees.
      _state.set(Ready<T>(current.data as T));
      return;
    }
    _state.set(Ready<T>(value));
    _keep(value);
  }

  /// Fetches again, keeping the current value visible meanwhile. Calls made
  /// while a fetch is already running share that fetch.
  Future<void> reload() {
    if (_overridden) {
      return Future<void>.value();
    }
    if (_effect == null) {
      _ensureStarted();
    } else if (_inFlight == null) {
      _reloadTick.update((int n) => n + 1);
    }
    return _inFlight ?? Future<void>.value();
  }

  /// Drops the value, also the one kept on the device, and goes back to
  /// loading. If something is showing this resource it fetches again;
  /// otherwise it fetches the next time it is read. Use it when the data
  /// belongs to a user who has signed out.
  void reset() {
    if (_overridden) {
      return;
    }
    _generation++;
    _inFlight = null;
    _fetchedAt = null;
    _cached?.clear();
    _state.set(Loading<T>());
    if (_effect != null) {
      _reloadTick.update((int n) => n + 1);
    }
  }

  /// Replaces the value locally, cancelling any fetch in progress.
  void set(T value) {
    _generation++;
    _inFlight = null;
    _fetchedAt = _now();
    _state.set(Ready<T>(value));
    _keep(value);
  }

  /// Changes the current value locally, for example to show an edit before
  /// the server confirms it. Does nothing when there is no value yet.
  void mutate(T Function(T current) change) {
    final Async<T> current = _state.peek();
    if (current.hasData) {
      set(change(current.data as T));
    }
  }

  /// Shows [value] while an example or test is active. Nothing is fetched.
  Override withData(T value) => _override(Ready<T>(value));

  /// Shows the loading state while an example or test is active.
  Override pending() => _override(Loading<T>());

  /// Shows the failed state while an example or test is active.
  Override failing([Object error = 'Example error']) => _override(Failed<T>(error));

  Override _override(Async<T> shown) {
    late Async<T> saved;
    return Override(
      apply: () {
        saved = _state.peek();
        _overridden = true;
        _generation++;
        _inFlight = null;
        _state.set(shown);
      },
      restore: () {
        _overridden = false;
        _state.set(saved);
        if (_effect != null) {
          reload();
        }
      },
    );
  }

  /// Stops reacting to dependencies and drops any fetch in progress.
  void dispose() {
    _generation++;
    _inFlight = null;
    _effect?.dispose();
    _effect = null;
    _cachedResources.remove(this);
  }

  @override
  String toString() => 'resource(${_state.peek()})';
}

/// Creates async data from a function that fetches it.
///
/// ```dart
/// final todos = resource(() => api.list('/todos'));
/// todos();          // Loading, Ready or Failed
/// todos.reload();   // refresh, keeping the old value on screen
/// ```
///
/// State that [fetch] reads before its first `await` is tracked: when it
/// changes, the resource fetches again and ignores the older answer.
Resource<T> resource<T>(
  Future<T> Function() fetch, {
  int retries = 0,
  Duration retryDelay = const Duration(milliseconds: 400),
  Duration? staleAfter,
  String? cache,
  Shape<T>? shape,
  bool Function()? when,
  Object? Function(T value)? toJson,
  T Function(Object? json)? fromJson,
  DateTime Function()? now,
}) {
  toJson ??= shape?.toJson;
  fromJson ??= shape?.fromJson;
  return Resource<T>(
    fetch,
    retries: retries,
    retryDelay: retryDelay,
    staleAfter: staleAfter,
    cache: cache,
    when: when,
    toJson: toJson,
    fromJson: fromJson,
    now: now,
  );
}
