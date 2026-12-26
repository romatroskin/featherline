import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'api.dart';
import 'repos.dart';

final secureStorageProvider = Provider<FlutterSecureStorage>((ref) => const FlutterSecureStorage());

/// The token of the signed-in user, or null when nobody is signed in.
final authProvider = AsyncNotifierProvider<AuthNotifier, String?>(AuthNotifier.new);

class AuthNotifier extends AsyncNotifier<String?> {
  static const _key = 'token';

  @override
  Future<String?> build() => ref.read(secureStorageProvider).read(key: _key);

  /// Checks [token] with the server, and keeps it if it is accepted.
  Future<void> signIn(String token) async {
    await ref.read(apiProvider).checkToken(token);
    await ref.read(secureStorageProvider).write(key: _key, value: token);
    state = AsyncData(token);
  }

  /// Forgets the token and everything that belonged to the user.
  Future<void> signOut() async {
    if (state.value == null) {
      return;
    }
    state = const AsyncData(null);
    await ref.read(secureStorageProvider).delete(key: _key);
    await ref.read(repoCacheProvider).clear();
    ref.invalidate(filterProvider);
  }
}

/// Why signing in failed, in words for the user.
String signInProblem(Object error) {
  if (error is DioException && error.response?.statusCode == 401) {
    return 'The token was not accepted';
  }
  return describe(error);
}
