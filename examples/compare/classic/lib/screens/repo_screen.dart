import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../repos.dart';

class RepoScreen extends ConsumerWidget {
  const RepoScreen({super.key, required this.path});

  /// `owner/name`.
  final String path;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(repoProvider(path));
    return Scaffold(
      appBar: AppBar(title: Text(path.split('/').last)),
      body: SafeArea(
        child: repo.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stack) => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(describe(error), textAlign: TextAlign.center),
                const SizedBox(height: 12),
                OutlinedButton(onPressed: () => ref.invalidate(repoProvider(path)), child: const Text('Try again')),
              ],
            ),
          ),
          data: (repo) => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(repo.description ?? 'No description'),
              const SizedBox(height: 8),
              Text('★ ${repo.stars}', style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}
