import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth.dart';
import 'models.dart';

/// Null in the app. Tests put a stand-in for the network here.
final httpClientAdapterProvider = Provider<HttpClientAdapter?>((ref) => null);

final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: 'https://api.github.com',
      headers: {'Accept': 'application/vnd.github+json'},
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 20),
    ),
  );
  final adapter = ref.watch(httpClientAdapterProvider);
  if (adapter != null) {
    dio.httpClientAdapter = adapter;
  }
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        final token = ref.read(authProvider).value;
        if (token != null && !options.headers.containsKey('Authorization')) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
      onError: (error, handler) {
        if (error.response?.statusCode == 401) {
          ref.read(authProvider.notifier).signOut();
        }
        handler.next(error);
      },
    ),
  );
  ref.onDispose(dio.close);
  return dio;
});

final apiProvider = Provider<GitHubApi>((ref) => GitHubApi(ref.watch(dioProvider)));

class RepoPage {
  const RepoPage(this.items, this.next);

  final List<Repo> items;

  /// The address of the next page, or null on the last one.
  final String? next;
}

class GitHubApi {
  GitHubApi(this._dio);

  final Dio _dio;

  Future<void> checkToken(String token) =>
      _dio.get<dynamic>('/user', options: Options(headers: {'Authorization': 'Bearer $token'}));

  Future<RepoPage> repos(String? next) async {
    final response = next == null
        ? await _dio.get<List<dynamic>>('/user/repos', queryParameters: {'per_page': 30})
        : await _dio.getUri<List<dynamic>>(Uri.parse(next));
    return RepoPage([
      for (final item in response.data!) Repo.fromJson(item as Map<String, dynamic>),
    ], nextLink(response.headers.value('link')));
  }

  Future<Repo> repo(String path) async {
    final response = await _dio.get<Map<String, dynamic>>('/repos/$path');
    return Repo.fromJson(response.data!);
  }
}

/// The address marked `rel="next"` in a Link header.
String? nextLink(String? header) {
  if (header == null) {
    return null;
  }
  for (final part in header.split(',')) {
    final match = RegExp(r'<([^>]+)>\s*;\s*rel="next"').firstMatch(part);
    if (match != null) {
      return match.group(1);
    }
  }
  return null;
}

/// Whether [error] means there was no connection or no answer in time.
bool isOffline(Object error) =>
    error is DioException &&
    const {
      DioExceptionType.connectionError,
      DioExceptionType.connectionTimeout,
      DioExceptionType.receiveTimeout,
      DioExceptionType.sendTimeout,
    }.contains(error.type);

/// [error] in words for the user.
String describe(Object error) {
  if (isOffline(error)) {
    return 'No connection';
  }
  if (error is DioException && error.response != null) {
    final data = error.response!.data;
    final message = data is Map ? data['message'] : null;
    return message is String ? message : 'The server answered ${error.response!.statusCode}';
  }
  return '$error';
}
