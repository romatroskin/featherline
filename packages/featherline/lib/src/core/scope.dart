/// Things that belong to whoever is signed in. Pure Dart.
library;

import 'outbox.dart';
import 'keyed.dart';
import 'paged.dart';
import 'reactive.dart';
import 'reset.dart';
import 'resource.dart';
import 'shape.dart';
import 'storage.dart';

/// A lifetime between the app's and a screen's: the time someone is signed
/// in. Create one with [scope].
class Scope<K extends Object> {
  Scope._(this.name, this._key) {
    // Runs for as long as the app does.
    effect(() {
      final K? now = _key();
      final K? before = _last;
      _last = now;
      // Opening changes nothing: there is nothing of anyone's to drop, and
      // the key appearing at start, when it is read back from the device,
      // must not wipe what was kept for this very user.
      if (before != null && now != before) {
        untracked(_drop);
      }
    });
  }

  /// Tells this scope's saved things apart from another's.
  final String name;

  final K? Function() _key;
  K? _last;
  // Held weakly: a member made for one screen (with `keep`) goes away with
  // the screen, and must not be kept alive by its scope.
  final List<WeakReference<Object>> _members = <WeakReference<Object>>[];

  // The names under which members keep things on the device. Kept on the
  // device too: a member that this run of the app never touched has not
  // been created, yet what it saved earlier still has to go.
  late final Stored<List<String>> _savedUnder = storedState<List<String>>(
    '_scope.$name',
    const <String>[],
    fromJson: (Object? json) => <String>[for (final Object? key in json! as List<Object?>) key! as String],
  );

  /// Whether someone is signed in. Subscribes, so a guard follows it:
  /// `guard(() => session.isOpen, orElse: signIn)`.
  bool get isOpen => _key() != null;

  /// What identifies the user, such as their token. Does not subscribe.
  /// Throws when nobody is signed in; code that can run then should check
  /// [isOpen] first.
  K get key {
    final K? now = untracked(_key);
    if (now == null) {
      throw StateError('The scope "$name" is closed: nobody is signed in.');
    }
    return now;
  }

  void _drop() {
    resetAll(<Object>[for (final WeakReference<Object> member in _members) ?member.target]);
    // An example or a check changed the key; nothing real may be deleted.
    if (isJournaling) {
      return;
    }
    // What was saved by members this run never created.
    for (final String key in _savedUnder.peek()) {
      activeStore.delete(key);
    }
  }

  void _remember(String key) {
    if (isJournaling || _savedUnder.peek().contains(key)) {
      return;
    }
    _savedUnder.set(<String>[..._savedUnder.peek(), key]);
  }

  void _unremember(String key) {
    if (isJournaling || !_savedUnder.peek().contains(key)) {
      return;
    }
    _savedUnder.set(<String>[
      for (final String saved in _savedUnder.peek())
        if (saved != key) saved,
    ]);
  }

  /// Makes [thing] belong to this scope, so it is reset when the user signs
  /// out or changes. For anything [resetAll] takes.
  T own<T extends Object>(T thing) {
    _members
      ..removeWhere((WeakReference<Object> member) => member.target == null)
      ..add(WeakReference<Object>(thing));
    return thing;
  }

  /// State that goes back to [initial] when the user signs out.
  Cell<T> state<T>(T initial) => own(Cell<T>(initial));

  /// Saved state that is forgotten when the user signs out.
  Stored<T> stored<T>(
    String key,
    T initial, {
    Shape<T>? shape,
    Object? Function(T value)? toJson,
    T Function(Object? json)? fromJson,
  }) {
    _remember(key);
    return own(storedState<T>(key, initial, shape: shape, toJson: toJson, fromJson: fromJson));
  }

  /// A resource that is fetched only while someone is signed in, and dropped,
  /// with what it kept on the device, when they sign out.
  Resource<T> resource<T>(
    Future<T> Function() fetch, {
    int retries = 0,
    Duration retryDelay = const Duration(milliseconds: 400),
    Duration? staleAfter,
    String? cache,
    Shape<T>? shape,
    Object? Function(T value)? toJson,
    T Function(Object? json)? fromJson,
  }) {
    if (cache != null) {
      _remember('cache.$cache');
    }
    return own(
      Resource<T>(
        fetch,
        retries: retries,
        retryDelay: retryDelay,
        staleAfter: staleAfter,
        cache: cache,
        when: () => isOpen,
        toJson: toJson ?? shape?.toJson,
        fromJson: fromJson ?? shape?.fromJson,
      ),
    );
  }

  /// One resource per key, each fetched only while someone is signed in.
  /// All of them, with what they kept on the device, are dropped when the
  /// user signs out. See [resources].
  Resources<K, T> resources<K, T>(
    Future<T> Function(K key) fetch, {
    int keep = 20,
    int retries = 0,
    Duration? staleAfter,
    String? cache,
    Shape<T>? shape,
  }) => own(
    Resources<K, T>(
      fetch,
      keep: keep,
      retries: retries,
      staleAfter: staleAfter,
      cache: cache,
      shape: shape,
      when: () => isOpen,
      onCached: _remember,
      onForgotten: _unremember,
    ),
  );

  /// A paged list that is fetched only while someone is signed in, and
  /// dropped when they sign out.
  ///
  /// With [cache], up to [cacheLimit] items are kept on the device.
  Paged<T, C> paged<T, C>(
    Future<Chunk<T>> Function(C? cursor) fetch, {
    String? cache,
    Shape<T>? shape,
    int cacheLimit = 60,
  }) {
    if (cache != null) {
      _remember('cache.$cache');
    }
    return own(Paged<T, C>(fetch, cache: cache, shape: shape, when: () => isOpen, cacheLimit: cacheLimit));
  }

  /// A queued write whose waiting entries are dropped, unsent, when the user
  /// signs out, so one user's writes are never sent as another.
  Queued<T> queued<T>(
    String name,
    Future<void> Function(T value) send, {
    Shape<T>? shape,
    Object? Function(T value)? toJson,
    T Function(Object? json)? fromJson,
    bool Function(Object error)? rejectIf,
    void Function(T value, Object error)? onRejected,
    Object? Function(T value)? about,
  }) => own(
    queuedWrite<T>(
      name,
      send,
      shape: shape,
      toJson: toJson,
      fromJson: fromJson,
      rejectIf: rejectIf,
      onRejected: onRejected,
      about: about,
    ),
  );
}

/// Declares the time someone is signed in as a lifetime of its own.
///
/// ```dart
/// final token = secret('token');
/// final session = scope('session', token.call);
///
/// final repos = session.resource(() => api.repos(session.key), cache: 'repos');
/// final draft = session.stored('draft', '');
/// final filter = session.state(Filter.all);
/// ```
///
/// [key] says who is signed in; null means nobody. Everything made through
/// the scope belongs to that user:
///
/// * resources and paged lists are not fetched while nobody is signed in;
/// * when the user signs out, or a different one signs in, all of it is
///   reset: state to its first value, data dropped, what was saved or kept
///   on the device forgotten, waiting writes discarded.
///
/// So signing out is `token.clear()`, and no file needs a list of what to
/// reset.
Scope<K> scope<K extends Object>(String name, K? Function() key) => Scope<K>._(name, key);
