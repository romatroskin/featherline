/// Lists that load a page at a time. Pure Dart: no Flutter imports.
library;

import 'dart:async';

import 'reactive.dart';
import 'resource.dart';

/// One page of results: its [items] and the cursor for the page after it.
/// A null [next] means this was the last page.
class Chunk<T> {
  const Chunk(this.items, {this.next});

  final List<T> items;

  /// The cursor to pass for the following page, of the type the fetch
  /// function takes, or null when there are no more pages.
  final Object? next;
}

/// A list that loads page by page. Create one with [paged].
///
/// Reading it gives the items loaded so far, as [Loading], [Ready] or
/// [Failed], exactly like a resource.
class Paged<T, C> implements Readable<Async<List<T>>> {
  Paged(this._fetch);

  final Future<Chunk<T>> Function(C? cursor) _fetch;

  final Cell<Async<List<T>>> _state = Cell<Async<List<T>>>(Loading<List<T>>());
  final Cell<bool> _hasMore = Cell<bool>(false);
  final Cell<bool> _loadingMore = Cell<bool>(false);
  final Cell<Object?> _moreError = Cell<Object?>(null);
  final Cell<int> _reloadTick = Cell<int>(0);

  Effect? _effect;
  int _generation = 0;
  C? _next;
  Future<void>? _firstInFlight;
  Future<void>? _moreInFlight;
  bool _overridden = false;

  /// Reads the items loaded so far. The first read loads the first page.
  @override
  Async<List<T>> call() {
    _ensureStarted();
    return _state();
  }

  @override
  Async<List<T>> peek() => _state.peek();

  /// The items loaded so far, or null before the first page arrives.
  List<T>? get data => call().data;

  /// Whether there is another page to load.
  bool get hasMore => _hasMore();

  /// Whether a further page is being loaded.
  bool get isLoadingMore => _loadingMore();

  /// Whether the first page is loading or reloading.
  bool get isLoading => call().isLoading;

  /// What loading the first page threw, if it failed.
  Object? get error => call().error;

  /// What the last [loadMore] threw, or null. The items stay as they were.
  Object? get moreError => _moreError();

  void _ensureStarted() {
    if (_effect != null || _overridden) {
      return;
    }
    // As with a resource, state read by the fetch function before its first
    // await is a dependency: when it changes, the list starts over.
    _effect = effect(() {
      _reloadTick();
      _startFirst();
    });
  }

  void _startFirst() {
    final int generation = ++_generation;
    final Async<List<T>> current = _state.peek();
    batch(() {
      if (current is! Loading<List<T>>) {
        _state.set(
          current.hasData ? Loading<List<T>>.keeping(current.data!) : Loading<List<T>>(),
        );
      }
      _loadingMore.set(false);
      _moreError.set(null);
    });
    _moreInFlight = null;
    _firstInFlight = _settleFirst(generation, Future<Chunk<T>>.sync(() => _fetch(null)));
  }

  Future<void> _settleFirst(int generation, Future<Chunk<T>> pending) async {
    final Chunk<T> chunk;
    try {
      chunk = await pending;
    } catch (error, stackTrace) {
      if (generation != _generation) {
        return;
      }
      _firstInFlight = null;
      final Async<List<T>> current = _state.peek();
      _state.set(
        current.hasData
            ? Failed<List<T>>.keeping(error, stackTrace, current.data!)
            : Failed<List<T>>(error, stackTrace),
      );
      return;
    }
    if (generation != _generation) {
      return;
    }
    _firstInFlight = null;
    _next = chunk.next as C?;
    batch(() {
      _hasMore.set(chunk.next != null);
      _state.set(Ready<List<T>>(List<T>.unmodifiable(chunk.items)));
    });
  }

  /// Drops every loaded page and goes back to loading. If something is
  /// showing this list it starts over; otherwise it does the next time it is
  /// read.
  void reset() {
    if (_overridden) {
      return;
    }
    _generation++;
    _firstInFlight = null;
    _moreInFlight = null;
    _next = null;
    batch(() {
      _state.set(Loading<List<T>>());
      _hasMore.set(false);
      _loadingMore.set(false);
      _moreError.set(null);
    });
    if (_effect != null) {
      _reloadTick.update((int n) => n + 1);
    }
  }

  /// Loads the next page and adds it to the end. Does nothing when there is
  /// no further page, or while the first page or another page is loading, so
  /// it is safe to call as often as a list scrolls near its end.
  Future<void> loadMore() {
    if (_overridden || !_hasMore.peek() || _firstInFlight != null) {
      return Future<void>.value();
    }
    return _moreInFlight ??= _settleMore(_generation);
  }

  Future<void> _settleMore(int generation) async {
    batch(() {
      _loadingMore.set(true);
      _moreError.set(null);
    });
    final Chunk<T> chunk;
    try {
      chunk = await Future<Chunk<T>>.sync(() => untracked(() => _fetch(_next)));
    } catch (error) {
      if (generation == _generation) {
        _moreInFlight = null;
        batch(() {
          _loadingMore.set(false);
          _moreError.set(error);
        });
      }
      return;
    }
    if (generation != _generation) {
      return;
    }
    _moreInFlight = null;
    _next = chunk.next as C?;
    final List<T> current = _state.peek().data ?? <T>[];
    batch(() {
      _loadingMore.set(false);
      _hasMore.set(chunk.next != null);
      _state.set(Ready<List<T>>(List<T>.unmodifiable(<T>[...current, ...chunk.items])));
    });
  }

  /// Starts over from the first page, keeping the current items visible
  /// until the new first page arrives. Calls made while that is running
  /// share it.
  Future<void> reload() {
    if (_overridden) {
      return Future<void>.value();
    }
    if (_effect == null) {
      _ensureStarted();
    } else if (_firstInFlight == null) {
      _reloadTick.update((int n) => n + 1);
    }
    return _firstInFlight ?? Future<void>.value();
  }

  /// Changes the loaded items locally, for example to show an edit before
  /// the server confirms it. Does nothing before the first page arrives.
  void mutate(List<T> Function(List<T> current) change) {
    final Async<List<T>> current = _state.peek();
    if (current.hasData) {
      _state.set(Ready<List<T>>(List<T>.unmodifiable(change(current.data!))));
    }
  }

  /// Shows [items] while an example or test is active. Nothing is fetched.
  Override withData(List<T> items, {bool hasMore = false}) =>
      _override(Ready<List<T>>(List<T>.unmodifiable(items)), hasMore: hasMore);

  /// Shows the first page loading while an example or test is active.
  Override pending() => _override(Loading<List<T>>());

  /// Shows the first page failed while an example or test is active.
  Override failing([Object error = 'Example error']) => _override(Failed<List<T>>(error));

  /// Shows [items] with the next page loading.
  Override loadingMore(List<T> items) =>
      _override(Ready<List<T>>(List<T>.unmodifiable(items)), hasMore: true, loadingMore: true);

  /// Shows [items] with the next page failed.
  Override failingMore(List<T> items, [Object error = 'Example error']) =>
      _override(Ready<List<T>>(List<T>.unmodifiable(items)), hasMore: true, moreError: error);

  Override _override(
    Async<List<T>> shown, {
    bool hasMore = false,
    bool loadingMore = false,
    Object? moreError,
  }) {
    late Async<List<T>> savedState;
    late bool savedHasMore;
    return Override(
      apply: () {
        savedState = _state.peek();
        savedHasMore = _hasMore.peek();
        _overridden = true;
        _generation++;
        _firstInFlight = null;
        _moreInFlight = null;
        batch(() {
          _state.set(shown);
          _hasMore.set(hasMore);
          _loadingMore.set(loadingMore);
          _moreError.set(moreError);
        });
      },
      restore: () {
        _overridden = false;
        batch(() {
          _state.set(savedState);
          _hasMore.set(savedHasMore);
          _loadingMore.set(false);
          _moreError.set(null);
        });
        if (_effect != null) {
          reload();
        }
      },
    );
  }

  /// Stops reacting to dependencies and drops anything in progress.
  void dispose() {
    _generation++;
    _firstInFlight = null;
    _moreInFlight = null;
    _effect?.dispose();
    _effect = null;
  }
}

/// Creates a list that loads page by page.
///
/// The function receives the cursor of the page to load, null for the first
/// page, and returns the items with the cursor of the page after it. The
/// cursor can be any type: annotate the parameter and it is checked.
///
/// ```dart
/// final feed = paged((int? page) async {
///   final result = await api.posts(page: page ?? 1);
///   return Chunk(result.items, next: result.isLast ? null : (page ?? 1) + 1);
/// });
/// ```
Paged<T, C> paged<T, C>(Future<Chunk<T>> Function(C? cursor) fetch) => Paged<T, C>(fetch);
