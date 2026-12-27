import 'dart:collection';

import 'reactive.dart';
import 'resource.dart';
import 'shape.dart';

/// One resource per key, made when first asked for and let go when too many
/// others have been used since. Create one with [resources].
///
/// ```dart
/// final repoAt = resources<String, Repo>((path) => server.get('/repos/$path', shape: repoShape));
///
/// repoAt('flutter/flutter').view((repo) => Text(repo.description))
/// ```
///
/// Asking for the same key again gives the same resource, with whatever it
/// has already loaded, so going back to a screen shows its data at once.
class Resources<K, T> implements Disposable {
  /// Resources that load through [fetch], keeping at most [keep] of them.
  /// Usually made with `resources` or `session.resources`.
  Resources(
    this._fetch, {
    this.keep = 20,
    this.retries = 0,
    this.staleAfter,
    this.cache,
    this.when,
    Shape<T>? shape,
    void Function(String key)? onCached,
    void Function(String key)? onForgotten,
  }) : assert(keep > 0, 'Keep at least one.'),
       _shape = shape,
       _onCached = onCached,
       _onForgotten = onForgotten;

  final Future<T> Function(K key) _fetch;

  /// How many resources are kept. When one more is asked for, the one used
  /// longest ago is let go, with what it kept on the device.
  final int keep;

  /// How many times a failed fetch is tried again.
  final int retries;

  /// How old a value may be before it is fetched again when shown.
  final Duration? staleAfter;

  /// The name values are kept under on the device, each under this name and
  /// its key. Null keeps nothing.
  final String? cache;

  /// Fetches only while this holds.
  final bool Function()? when;

  final Shape<T>? _shape;
  final void Function(String key)? _onCached;
  final void Function(String key)? _onForgotten;

  // In order of use: the first is the one used longest ago.
  final LinkedHashMap<K, Resource<T>> _live = LinkedHashMap<K, Resource<T>>();

  String? _cacheOf(K key) => cache == null ? null : '$cache.$key';

  /// The resource for [key]: the one already there, or a new one.
  Resource<T> call(K key) {
    final Resource<T>? existing = _live.remove(key);
    if (existing != null) {
      _live[key] = existing;
      return existing;
    }
    final String? name = _cacheOf(key);
    final Resource<T> made = Resource<T>(
      () => _fetch(key),
      retries: retries,
      staleAfter: staleAfter,
      cache: name,
      when: when,
      toJson: _shape?.toJson,
      fromJson: _shape?.fromJson,
    );
    if (name != null) {
      _onCached?.call('cache.$name');
    }
    _live[key] = made;
    while (_live.length > keep) {
      _letGo(_live.keys.first);
    }
    return made;
  }

  void _letGo(K key) {
    final Resource<T>? gone = _live.remove(key);
    if (gone == null) {
      return;
    }
    // Stopped first, so that dropping its value, also from the device, does
    // not start one last fetch.
    gone
      ..dispose()
      ..reset();
    final String? name = _cacheOf(key);
    if (name != null) {
      _onForgotten?.call('cache.$name');
    }
  }

  /// Whether a resource for [key] is being kept.
  bool has(K key) => _live.containsKey(key);

  /// How many resources are being kept.
  int get length => _live.length;

  /// Lets go of the resource for [key], with what it kept on the device.
  /// The next call for the key starts fresh.
  void forget(K key) => _letGo(key);

  /// Lets go of every resource, with what each kept on the device. Use it
  /// when the data belongs to a user who has signed out.
  void reset() {
    for (final K key in _live.keys.toList()) {
      _letGo(key);
    }
  }

  @override
  void dispose() {
    for (final Resource<T> resource in _live.values) {
      resource.dispose();
    }
    _live.clear();
  }
}

/// One resource per key, each loaded by [fetch] when first shown.
///
/// ```dart
/// final repoAt = resources<String, Repo>((path) => server.get('/repos/$path', shape: repoShape));
///
/// Widget repoView(String path) => Page(title: path, [
///   repoAt(path).view((repo) => Text(repo.description)),
/// ]);
/// ```
///
/// At most [keep] are held at once, 20 unless told otherwise; asking for
/// one more lets go of the one used longest ago. With [cache], each value
/// is also kept on the device under that name and its key, and dropped
/// from the device when its resource is let go, so what is saved stays
/// bounded too. The other options are those of [resource].
Resources<K, T> resources<K, T>(
  Future<T> Function(K key) fetch, {
  int keep = 20,
  int retries = 0,
  Duration? staleAfter,
  String? cache,
  Shape<T>? shape,
  bool Function()? when,
}) => Resources<K, T>(
  fetch,
  keep: keep,
  retries: retries,
  staleAfter: staleAfter,
  cache: cache,
  shape: shape,
  when: when,
);
