/// Languages. Pure Dart: no Flutter imports.
library;

import 'reactive.dart';

final Cell<String> _system = Cell<String>('en');
final Cell<String?> _chosen = Cell<String?>(null);

String _normalize(String tag) => tag.replaceAll('_', '-').toLowerCase();

/// The language in effect, as a tag such as `en`, `es` or `es-MX`: the one
/// set with [setLocale] if any, otherwise the device's.
///
/// Reading it subscribes, so anything showing translated text updates when
/// the language changes.
String currentLocale() => _chosen() ?? _system();

/// The language the user picked in the app, or null when the app follows
/// the device.
String? chosenLocale() => _chosen();

/// Makes the app use [tag], regardless of the device's language. Pass null
/// to follow the device again.
///
/// ```dart
/// Button('Español', onTap: () => setLocale('es'))
/// ```
void setLocale(String? tag) => _chosen.set(tag);

/// Records the device's language. The app root calls this; app code uses
/// [setLocale].
void setSystemLocale(String tag) => _system.set(tag);

const Set<String> _rightToLeft = <String>{
  'ar', 'arc', 'ckb', 'dv', 'fa', 'ha', 'he', 'khw', 'ks', 'ps', 'sd', 'ur', 'uz-af', 'yi', //
};

/// Whether text in the language [tag] runs from right to left.
bool isRightToLeft(String tag) {
  final String normal = _normalize(tag);
  return _rightToLeft.contains(normal) || _rightToLeft.contains(normal.split('-').first);
}

/// One value per language, such as an app's texts. Create one with
/// [localized]. Calling it gives the value for the language in effect.
class Localized<T> implements Readable<T> {
  /// One value per language tag, with [fallback] used for a language that has
  /// none. Usually made with `localized` or `byLanguage`.
  Localized(Map<String, T> byLocale, {String fallback = 'en'})
    : _byLocale = <String, T>{
        for (final MapEntry<String, T> entry in byLocale.entries) _normalize(entry.key): entry.value,
      },
      fallback = _normalize(fallback) {
    if (!_byLocale.containsKey(this.fallback)) {
      throw ArgumentError(
        'No value for the fallback language "$fallback". '
        'Add one, or pass fallback: with a language that has a value.',
      );
    }
  }

  final Map<String, T> _byLocale;

  /// The language used when there is no value for the one in effect.
  final String fallback;

  /// The languages that have a value.
  List<String> get locales => _byLocale.keys.toList(growable: false);

  /// The value for [tag]: an exact match such as `es-mx` first, then the
  /// language alone (`es`), then the [fallback].
  T resolve(String tag) {
    final String normal = _normalize(tag);
    final T? exact = _byLocale[normal];
    if (exact != null) {
      return exact;
    }
    final T? language = _byLocale[normal.split('-').first];
    return language ?? _byLocale[fallback] as T;
  }

  @override
  T call() => resolve(currentLocale());

  @override
  T peek() => resolve(untracked(currentLocale));
}

/// The value for the language in effect, out of one per language. Reading
/// it subscribes to the language, so what shows it updates on a change.
///
/// Write the app's texts as a function that returns this:
///
/// ```dart
/// Texts texts() => byLanguage({
///   'en': Texts('Todos', (n) => n == 1 ? '1 left' : '$n left'),
///   'es': Texts('Tareas', (n) => n == 1 ? 'Queda 1' : 'Quedan $n'),
/// });
///
/// Page(title: texts().title, [Text(texts().left(3))]);
/// ```
///
/// A function is evaluated each time it is read, so editing a text shows on
/// hot reload. The same map kept in a `final` (see [localized]) is built
/// once and needs a restart to change.
T byLanguage<T>(Map<String, T> byLocale, {String fallback = 'en'}) => Localized<T>(byLocale, fallback: fallback)();

/// Declares a value per language. Usually the value is a class holding the
/// app's texts, so a missing translation is a compile error and every use
/// is checked:
///
/// ```dart
/// class Texts(final String title, final String Function(int n) left);
///
/// final texts = localized({
///   'en': Texts('Todos', (n) => n == 1 ? '1 left' : '$n left'),
///   'es': Texts('Tareas', (n) => n == 1 ? 'Queda 1' : 'Quedan $n'),
/// });
///
/// Page(title: texts().title, [Text(texts().left(3))]);
/// ```
Localized<T> localized<T>(Map<String, T> byLocale, {String fallback = 'en'}) =>
    Localized<T>(byLocale, fallback: fallback);
