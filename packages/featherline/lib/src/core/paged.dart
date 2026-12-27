/// Lists that load a page at a time. Pure Dart: no Flutter imports.
library;

import 'dart:async';

import 'outbox.dart';
import 'reactive.dart';
import 'reveal.dart';
import 'resource.dart';
import 'shape.dart';
import 'storage.dart';

/// One page of results: its [items] and the cursor for the page after it.
/// A null [next] means this was the last page.
class Chunk<T> {
  /// A page holding [items]; [next] is the cursor for the page after it.
  const Chunk(this.items, {this.next});

  /// The items of this page.
  final List<T> items;

  /// The cursor to pass for the following page, of the type the fetch
  /// function takes, or null when there are no more pages.
  final Object? next;
}

/// A list that loads page by page. Create one with [paged].
///
/// Reading it gives the items loaded so far, as [Loading], [Ready] or
/// [Failed], exactly like a resource.
class Paged<T, C> implements Readable<Async<List<T>>>, Disposable {
  /// A list that loads page by page through its fetch function. Usually made
  /// with `paged` or `session.paged`.
  Paged(this._fetch, {this.cache, Shape<T>? shape, this.when, this.cacheLimit = 60}) : _item = shape;

  final Future<Chunk<T>> Function(C? cursor) _fetch;

  /// When set, the items loaded so far are kept on the device under this
  /// name, up to [cacheLimit]. The next start shows them at once while the
  /// first page loads, and keeps showing them if loading fails.
  final String? cache;

  /// The most items kept on the device.
  final int cacheLimit;

  /// When given, nothing is fetched while it answers false. It is tracked,
  /// so fetching starts by itself when it turns true.
  final bool Function()? when;

  final Shape<T>? _item;
  late final Stored<Object?>? _cached = cache == null ? null : stored<Object?>('cache.$cache', null);
  static bool _reloadsOnDrain = false;
  static final Set<Paged<Object?, Object?>> _cachedLists = <Paged<Object?, Object?>>{};

  /// Shows the items kept from an earlier run while the first page loads.
  void _restore() {
    final Stored<Object?>? cached = _cached;
    if (cached == null) {
      return;
    }
    _cachedLists.add(this);
    if (!_reloadsOnDrain) {
      _reloadsOnDrain = true;
      outbox.onDrained(() {
        for (final Paged<Object?, Object?> list in _cachedLists) {
          list.reload();
        }
      });
    }
    final Object? kept = cached.peek();
    final Async<List<T>> now = _state.peek();
    if (kept is Map && kept['v'] is List && now is Loading<List<T>> && !now.hasData) {
      try {
        final Shape<T>? item = _item;
        _state.set(
          Loading<List<T>>.keeping(
            List<T>.unmodifiable(<T>[
              for (final Object? json in kept['v'] as List<Object?>) item == null ? json as T : item.fromJson(json),
            ]),
          ),
        );
      } catch (_) {
        // Kept by an older version in a shape this one cannot read.
      }
    }
  }

  void _keep(List<T> items) {
    final Stored<Object?>? cached = _cached;
    if (cached == null) {
      return;
    }
    try {
      final Shape<T>? item = _item;
      cached.set(<String, Object?>{
        'v': <Object?>[for (final T value in items.take(cacheLimit)) item == null ? value : item.toJson(value)],
      });
    } catch (_) {
      // Items that cannot be kept are still shown; they are only not cached.
    }
  }

  final Cell<Async<List<T>>> _state = Cell<Async<List<T>>>(Loading<List<T>>());
  final Cell<bool> _hasMore = Cell<bool>(false);
  final Cell<bool> _loadingMore = Cell<bool>(false);
  final Cell<Object?> _moreError = Cell<Object?>(null);
  final Cell<int> _reloadTick = Cell<int>(0);

  /// Asks whatever shows this list to bring an item, or the end, into
  /// view. The list component watches it.
  final Reveal<T> revealing = Reveal<T>();

  /// Asks whatever shows this list to scroll to [item], for example one a
  /// link points at.
  void show(T item) => revealing(item);

  /// Asks whatever shows this list to scroll to its end, for example after
  /// adding an item there that the user has just written.
  void showEnd() => revealing.end();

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
    _restore();
    // As with a resource, state read by the fetch function before its first
    // await is a dependency: when it changes, the list starts over.
    _effect = effect(() {
      _reloadTick();
      if (when?.call() ?? true) {
        _startFirst();
      }
    });
  }

  void _startFirst() {
    final int generation = ++_generation;
    final Async<List<T>> current = _state.peek();
    batch(() {
      if (current is! Loading<List<T>>) {
        _state.set(current.hasData ? Loading<List<T>>.keeping(current.data!) : Loading<List<T>>());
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
    final Async<List<T>> shown = _state.peek();
    if (cache != null && outbox.hasPending && shown.hasData) {
      // Changes made on this device are still waiting to be sent, and the
      // server's answer does not include them yet. Keep what the user sees.
      _state.set(Ready<List<T>>(shown.data!));
      return;
    }
    _next = chunk.next as C?;
    final List<T> items = List<T>.unmodifiable(chunk.items);
    batch(() {
      _hasMore.set(chunk.next != null);
      _state.set(Ready<List<T>>(items));
    });
    _keep(items);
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
    _cached?.clear();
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
      final List<T> items = List<T>.unmodifiable(<T>[...current, ...chunk.items]);
      _state.set(Ready<List<T>>(items));
      _keep(items);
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
      final List<T> items = List<T>.unmodifiable(change(current.data!));
      _state.set(Ready<List<T>>(items));
      _keep(items);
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

  Override _override(Async<List<T>> shown, {bool hasMore = false, bool loadingMore = false, Object? moreError}) {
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
Paged<T, C> paged<T, C>(
  Future<Chunk<T>> Function(C? cursor) fetch, {
  String? cache,
  Shape<T>? shape,
  bool Function()? when,
  int cacheLimit = 60,
}) => Paged<T, C>(fetch, cache: cache, shape: shape, when: when, cacheLimit: cacheLimit);
