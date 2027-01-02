/// State that survives restarts. Pure Dart: no Flutter imports.
library;

import 'dart:convert';

import 'reactive.dart';
import 'shape.dart';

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
  /// A store in memory, starting with [contents] when given.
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

/// A store in use and the state kept in it. There are two: one for ordinary
/// saved state and one for secrets.
class _Vault {
  Store store = MemoryStore();
  final Map<String, Stored<Object?>> cells = <String, Stored<Object?>>{};

  void use(Store next) {
    store = next;
    batch(() {
      for (final Stored<Object?> cell in cells.values) {
        cell._hydrate();
      }
    });
  }

  Future<bool> open(Store next) async {
    try {
      await next.load();
    } catch (error) {
      storeError.set(error);
      use(MemoryStore());
      return false;
    }
    use(next);
    return true;
  }
}

final _Vault _plain = _Vault();
final _Vault _secrets = _Vault();

/// The store saved state is kept in.
Store get activeStore => _plain.store;

/// For Quill, the inspector: every saved state and secret the app has made
/// so far. Not part of the public API.
List<Stored<Object?>> savedForQuill() => <Stored<Object?>>[..._plain.cells.values, ..._secrets.cells.values];

/// The store secrets are kept in.
Store get activeSecretStore => _secrets.store;

/// Starts keeping saved state in [store], and gives every piece of saved
/// state the value the store holds for it. The app root calls this; call it
/// yourself only in tests.
///
/// If [store] cannot be opened, saved state falls back to memory for this
/// run and the returned future completes with false.
Future<bool> openStore(Store store) => _plain.open(store);

/// Like [openStore], for a store that is already loaded.
void useStore(Store store) => _plain.use(store);

/// Like [openStore], for the store that keeps secrets.
Future<bool> openSecretStore(Store store) => _secrets.open(store);

/// Like [openSecretStore], for a store that is already loaded.
void useSecretStore(Store store) => _secrets.use(store);

/// The last thing that went wrong while opening the store or saving to it,
/// or null. Saved state keeps working in memory when the device's storage
/// fails; read this to tell the user or to report it.
final Cell<Object?> storeError = Cell<Object?>(null);

final Set<Future<void>> _writing = <Future<void>>{};

void _guard(Future<void> Function() work) {
  late final Future<void> done;
  done = () async {
    try {
      await work();
    } catch (error) {
      storeError.set(error);
    }
  }().whenComplete(() => _writing.remove(done));
  _writing.add(done);
}

/// Completes when everything saved so far has reached its store.
///
/// Saved state is written as it changes, without anything waiting for the
/// disk. That is right for an app that stays open. Work that ends as soon
/// as it is done (a task run in the background) waits for this before it
/// says so, or what it saved last may be lost.
Future<void> whenSaved() async {
  while (_writing.isNotEmpty) {
    await Future.wait(_writing.toList());
  }
}

/// A piece of state that is saved whenever it changes and restored when the
/// app starts again. Create one with [stored].
class Stored<T> extends Cell<T> {
  Stored._(this._vault, this.key, this.initial, this._toJson, this._fromJson) : super(initial) {
    _hydrate();
  }

  final _Vault _vault;

  /// The name the value is saved under.
  final String key;

  /// Whether this is kept in the device's secure storage, as made by
  /// `secret`. Its value is then not for showing: not in a log, not to a tool.
  bool get isSecret => identical(_vault, _secrets);

  /// The value before anything has been saved, and after [clear].
  final T initial;

  final Object? Function(T value) _toJson;
  final T Function(Object? json) _fromJson;

  void _hydrate() {
    final String? raw = _vault.store.read(key);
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
    _guard(() => _vault.store.write(key, text));
  }

  /// The same as [clear].
  @override
  void reset() => clear();

  /// Puts the value back to [initial] and forgets what was saved.
  void clear() {
    super.set(initial);
    if (!isJournaling) {
      _guard(() => _vault.store.delete(key));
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
/// pass its [shape], `stored('todos', <Todo>[], shape: todoShape.list)`, or
/// say by hand how to turn it into JSON and back:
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
  Shape<T>? shape,
  Object? Function(T value)? toJson,
  T Function(Object? json)? fromJson,
}) => storedState<T>(key, initial, shape: shape, toJson: toJson, fromJson: fromJson);

/// The function behind [stored], for code where that name is taken.
Stored<T> storedState<T>(
  String key,
  T initial, {
  Shape<T>? shape,
  Object? Function(T value)? toJson,
  T Function(Object? json)? fromJson,
}) {
  toJson ??= shape?.toJson;
  fromJson ??= shape?.fromJson;
  final Stored<Object?>? existing = _plain.cells[key];
  if (existing != null) {
    if (existing is! Stored<T>) {
      throw StateError(
        'Saved state "$key" already exists with a different type '
        '(${existing.runtimeType}); a key belongs to one piece of state.',
      );
    }
    return existing;
  }
  final cell = Stored<T>._(_plain, key, initial, toJson ?? (T value) => value, fromJson ?? (Object? json) => json as T);
  _plain.cells[key] = cell;
  return cell;
}

/// Creates a piece of text that is kept in the device's protected storage:
/// the keychain on iOS and macOS, encrypted storage on Android. Use it for
/// tokens, passwords and anything else that must not be readable by others.
///
/// ```dart
/// final token = secret('token');
/// token.set(response.token);   // saved, encrypted
/// token();                     // null until something is saved
/// token.clear();               // sign out
/// ```
///
/// It is state like any other, so a guard that reads it reacts when the
/// user signs in or out.
Stored<String?> secret(String key) => _secrets.cells.putIfAbsent(
  key,
  () => Stored<String?>._(_secrets, key, null, (String? v) => v, (Object? json) => json as String?),
) as Stored<String?>;
