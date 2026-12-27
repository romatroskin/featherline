import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/storage.dart';

/// Keeps saved state on the device: in user defaults on iOS and macOS,
/// shared preferences on Android, local storage on the web. The app root
/// opens one by itself.
///
/// It is for small things such as settings and drafts. It is not encrypted,
/// so it is not the place for passwords or tokens; those go in a [SecretStore].
class DeviceStore implements Store {
  /// A store whose keys on the device start with [prefix].
  DeviceStore({this.prefix = 'featherline.'});

  /// Put in front of every key, so saved state does not collide with other
  /// code that uses the same storage.
  final String prefix;

  SharedPreferencesWithCache? _preferences;

  @override
  Future<void> load() async {
    _preferences = await SharedPreferencesWithCache.create(cacheOptions: const SharedPreferencesWithCacheOptions());
  }

  @override
  String? read(String key) {
    try {
      return _preferences?.getString('$prefix$key');
    } catch (_) {
      // Something else wrote a value of another kind under this key.
      return null;
    }
  }

  @override
  Future<void> write(String key, String value) async => _preferences?.setString('$prefix$key', value);

  @override
  Future<void> delete(String key) async => _preferences?.remove('$prefix$key');
}

/// Keeps secrets in the device's protected storage: the keychain on iOS and
/// macOS, encrypted storage on Android. The app root opens one by itself.
class SecretStore implements Store {
  /// A secret store whose keys on the device start with [prefix].
  SecretStore({this.prefix = 'featherline.'});

  /// Put in front of every key.
  final String prefix;

  static const FlutterSecureStorage _storage = FlutterSecureStorage();
  Map<String, String> _values = <String, String>{};

  @override
  Future<void> load() async => _values = await _storage.readAll();

  @override
  String? read(String key) => _values['$prefix$key'];

  @override
  Future<void> write(String key, String value) {
    _values['$prefix$key'] = value;
    return _storage.write(key: '$prefix$key', value: value);
  }

  @override
  Future<void> delete(String key) {
    _values.remove('$prefix$key');
    return _storage.delete(key: '$prefix$key');
  }
}
