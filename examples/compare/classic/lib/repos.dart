import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';
import 'auth.dart';
import 'models.dart';

/// Overridden in `main` with the instance loaded at start.
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) => throw UnimplementedError());

final repoCacheProvider = Provider<RepoCache>((ref) => RepoCache(ref.watch(sharedPreferencesProvider)));

/// The repositories last loaded, kept on the device.
class RepoCache {
  RepoCache(this._preferences);

  static const _key = 'cache.repos';
  static const _limit = 60;

  final SharedPreferences _preferences;

  List<Repo>? read() {
    final text = _preferences.getString(_key);
    if (text == null) {
      return null;
    }
    try {
      return [for (final item in jsonDecode(text) as List<dynamic>) Repo.fromJson(item as Map<String, dynamic>)];
    } on Object {
      return null;
    }
  }

  Future<void> write(List<Repo> repos) =>
      _preferences.setString(_key, jsonEncode([for (final repo in repos.take(_limit)) repo.toJson()]));

  Future<void> clear() => _preferences.remove(_key);
}

class ReposState {
  const ReposState({this.items = const [], this.next, this.isLoadingMore = false, this.moreError});

  final List<Repo> items;

  /// The address of the next page, or null when there is none.
  final String? next;
  final bool isLoadingMore;

  /// What loading the next page threw, if it failed.
  final Object? moreError;

  bool get hasMore => next != null;

  ReposState copyWith({
    List<Repo>? items,
    String? Function()? next,
    bool? isLoadingMore,
    Object? Function()? moreError,
  }) => ReposState(
    items: items ?? this.items,
    next: next == null ? this.next : next(),
    isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    moreError: moreError == null ? this.moreError : moreError(),
  );
}

final reposProvider = AsyncNotifierProvider<ReposNotifier, ReposState>(ReposNotifier.new);

class ReposNotifier extends AsyncNotifier<ReposState> {
  @override
  Future<ReposState> build() async {
    // Nothing is fetched while nobody is signed in.
    final token = ref.watch(authProvider).value;
    if (token == null) {
      return const ReposState();
    }
    // What was kept on the device shows at once, and stays if loading fails.
    final cached = ref.read(repoCacheProvider).read();
    if (cached != null) {
      state = AsyncData(ReposState(items: cached));
    }
    try {
      return await _firstPage();
    } on Object {
      if (cached != null) {
        return ReposState(items: cached);
      }
      rethrow;
    }
  }

  Future<ReposState> _firstPage() async {
    final page = await ref.read(apiProvider).repos(null);
    await ref.read(repoCacheProvider).write(page.items);
    return ReposState(items: page.items, next: page.next);
  }

  /// Loads the first page again. What is on screen stays if that fails.
  Future<void> refresh() async {
    final before = state.value;
    try {
      final fresh = await _firstPage();
      state = AsyncData(fresh);
    } on Object catch (error, stack) {
      if (before == null || before.items.isEmpty) {
        state = AsyncError(error, stack);
      }
    }
  }

  /// Loads the next page, if there is one and none is being loaded.
  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore || current.isLoadingMore) {
      return;
    }
    state = AsyncData(current.copyWith(isLoadingMore: true, moreError: () => null));
    try {
      final page = await ref.read(apiProvider).repos(current.next);
      final items = [...current.items, ...page.items];
      await ref.read(repoCacheProvider).write(items);
      state = AsyncData(current.copyWith(items: items, next: () => page.next, isLoadingMore: false));
    } on Object catch (error) {
      state = AsyncData(current.copyWith(isLoadingMore: false, moreError: () => error));
    }
  }
}

final filterProvider = NotifierProvider<FilterNotifier, String>(FilterNotifier.new);

class FilterNotifier extends Notifier<String> {
  @override
  String build() => '';

  void set(String value) => state = value;
}

/// The loaded repositories whose name contains the filter.
final shownReposProvider = Provider<List<Repo>>((ref) {
  final text = ref.watch(filterProvider).trim().toLowerCase();
  final items = ref.watch(reposProvider).value?.items ?? const <Repo>[];
  return [
    for (final repo in items)
      if (repo.name.toLowerCase().contains(text)) repo,
  ];
});

/// One repository, by `owner/name`.
final repoProvider = FutureProvider.autoDispose.family<Repo, String>((ref, path) {
  ref.watch(authProvider);
  return ref.watch(apiProvider).repo(path);
});
