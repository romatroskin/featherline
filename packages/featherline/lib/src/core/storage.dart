/// State that survives restarts. Pure Dart: no Flutter imports.
library;

import 'dart:convert';

import 'reactive.dart';

/// Somewhere to keep small pieces of text by key. The app root opens the
/// device's own store; tests and previews use a [MemoryStore].
abstract interface class Store {
  /// Gets the store ready. After it completes, [read] answers at once.
  Future<void> load();

  /// The text kept under [key], or null when there is none.
  String? read(String key);

  /// Keeps [value] under [key].
  Future<void> write(String key, String value);

  /// Forgets what is kept under [key].
  Future<void> delete(String key);
}

/// A store that lives in memory and forgets everything when the app closes.
/// Give it starting contents to stand in for values saved earlier.
class MemoryStore implements Store {
  MemoryStore([Map<String, String>? contents]) : contents = <String, String>{...?contents};

  /// What the store holds: JSON text by key.
  final Map<String, String> contents;

  @override
  Future<void> load() async {}

  @override
  String? read(String key) => contents[key];

  @override
  Future<void> write(String key, String value) async => contents[key] = value;

  @override
  Future<void> delete(String key) async => contents.remove(key);
}

Store _store = MemoryStore();
final Map<String, Stored<Object?>> _all = <String, Stored<Object?>>{};

/// The store saved state is kept in.
Store get activeStore => _store;

/// Starts keeping saved state in [store], and gives every piece of saved
/// state the value the store holds for it. The app root calls this; call it
/// yourself only in tests.
///
/// If [store] cannot be opened, saved state falls back to memory for this
/// run and the returned future completes with false.
Future<bool> openStore(Store store) async {
  try {
    await store.load();
  } catch (error) {
    storeError.set(error);
    useStore(MemoryStore());
    return false;
  }
  useStore(store);
  return true;
}

/// Like [openStore], for a store that is already loaded.
void useStore(Store store) {
  _store = store;
  batch(() {
    for (final Stored<Object?> cell in _all.values) {
      cell._hydrate();
    }
  });
}

/// The last thing that went wrong while opening the store or saving to it,
/// or null. Saved state keeps working in memory when the device's storage
/// fails; read this to tell the user or to report it.
final Cell<Object?> storeError = Cell<Object?>(null);

void _guard(Future<void> Function() work) {
  () async {
    try {
      await work();
    } catch (error) {
      storeError.set(error);
    }
  }();
}

/// A piece of state that is saved whenever it changes and restored when the
/// app starts again. Create one with [stored].
class Stored<T> extends Cell<T> {
  Stored._(this.key, this.initial, this._toJson, this._fromJson) : super(initial) {
    _hydrate();
  }

  /// The name the value is saved under.
  final String key;

  /// The value before anything has been saved, and after [clear].
  final T initial;

  final Object? Function(T value) _toJson;
  final T Function(Object? json) _fromJson;

  void _hydrate() {
    final String? raw = _store.read(key);
    T value = initial;
    if (raw != null) {
      try {
        value = _fromJson(jsonDecode(raw));
      } catch (_) {
        // Saved by an older version in a shape this one cannot read. The
        // starting value is safer than failing to open the app.
      }
    }
    super.set(value);
  }

  @override
  void set(T next) {
    final T before = peek();
    super.set(next);
    // Changes made inside a journal belong to a preview or a check and will
    // be undone, so they are not saved.
    if (isJournaling || identical(before, peek()) || before == peek()) {
      return;
    }
    final String text = jsonEncode(_toJson(peek()));
    _guard(() => _store.write(key, text));
  }

  /// Puts the value back to [initial] and forgets what was saved.
  void clear() {
    super.set(initial);
    if (!isJournaling) {
      _guard(() => _store.delete(key));
    }
  }
}

/// Creates state that is saved under [key] and restored on the next start.
///
/// ```dart
/// final theme = stored('theme', 'system');
/// theme.set('dark');   // saved; still 'dark' after a restart
/// ```
///
/// Text, numbers, booleans and null work as they are. For anything else,
/// say how to turn it into JSON and back:
///
/// ```dart
/// final recent = stored<List<String>>(
///   'recent',
///   const [],
///   fromJson: (json) => (json as List).cast<String>(),
/// );
/// final settings = stored(
///   'settings',
///   Settings.defaults,
///   toJson: (s) => s.toJson(),
///   fromJson: (json) => Settings.fromJson(json as Map<String, Object?>),
/// );
/// ```
///
/// Asking twice for the same [key] gives the same piece of state.
Stored<T> stored<T>(
  String key,
  T initial, {
  Object? Function(T value)? toJson,
  T Function(Object? json)? fromJson,
}) {
  final Stored<Object?>? existing = _all[key];
  if (existing != null) {
    if (existing is! Stored<T>) {
      throw StateError(
        'Saved state "$key" already exists with a different type '
        '(${existing.runtimeType}); a key belongs to one piece of state.',
      );
    }
    return existing;
  }
  final cell = Stored<T>._(
    key,
    initial,
    toJson ?? (T value) => value,
    fromJson ?? (Object? json) => json as T,
  );
  _all[key] = cell;
  return cell;
}
