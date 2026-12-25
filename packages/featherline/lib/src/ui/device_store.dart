import 'package:shared_preferences/shared_preferences.dart';

import '../core/storage.dart';

/// Keeps saved state on the device: in user defaults on iOS and macOS,
/// shared preferences on Android, local storage on the web. The app root
/// opens one by itself.
///
/// It is for small things such as settings and drafts. It is not encrypted,
/// so it is not the place for passwords or tokens.
class DeviceStore implements Store {
  DeviceStore({this.prefix = 'featherline.'});

  /// Put in front of every key, so saved state does not collide with other
  /// code that uses the same storage.
  final String prefix;

  SharedPreferencesWithCache? _preferences;

  @override
  Future<void> load() async {
    _preferences = await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(),
    );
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
  Future<void> write(String key, String value) async =>
      _preferences?.setString('$prefix$key', value);

  @override
  Future<void> delete(String key) async => _preferences?.remove('$prefix$key');
}
