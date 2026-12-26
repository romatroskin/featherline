import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../auth.dart';
import '../models.dart';
import '../repos.dart';

class ReposScreen extends ConsumerStatefulWidget {
  const ReposScreen({super.key});

  @override
  ConsumerState<ReposScreen> createState() => _ReposScreenState();
}

class _ReposScreenState extends ConsumerState<ReposScreen> {
  final _scroll = ScrollController();
  final _filter = TextEditingController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_loadMoreNearTheEnd);
  }

  @override
  void dispose() {
    _scroll.dispose();
    _filter.dispose();
    super.dispose();
  }

  void _loadMoreNearTheEnd() {
    if (_scroll.position.extentAfter < 300) {
      ref.read(reposProvider.notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final repos = ref.watch(reposProvider);
    final shown = ref.watch(shownReposProvider);
    final state = repos.value;
    // After an error or during a reload the provider still holds what it
    // had before, so "nothing loaded" has to be told from the items.
    final nothingLoaded = state == null || state.items.isEmpty;

    final Widget body;
    if (nothingLoaded && repos.isLoading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (nothingLoaded && repos.hasError) {
      body = _Message(text: describe(repos.error!), action: 'Try again', onAction: () => ref.invalidate(reposProvider));
    } else if (shown.isEmpty) {
      body = _Message(
        text: 'No repositories',
        action: 'Refresh',
        onAction: () => ref.read(reposProvider.notifier).refresh(),
      );
    } else {
      final showFooter = state != null && (state.hasMore || state.moreError != null);
      body = RefreshIndicator(
        onRefresh: () => ref.read(reposProvider.notifier).refresh(),
        child: ListView.separated(
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          itemCount: shown.length + (showFooter ? 1 : 0),
          separatorBuilder: (context, index) => const Divider(height: 1),
          itemBuilder: (context, index) {
            if (index == shown.length) {
              return _Footer(state: state!);
            }
            return _RepoTile(repo: shown[index]);
          },
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Repositories'),
        actions: [
          TextButton(onPressed: () => ref.read(authProvider.notifier).signOut(), child: const Text('Sign out')),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                controller: _filter,
                decoration: const InputDecoration(labelText: 'Filter', border: OutlineInputBorder()),
                onChanged: ref.read(filterProvider.notifier).set,
              ),
            ),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}

class _RepoTile extends StatelessWidget {
  const _RepoTile({required this.repo});

  final Repo repo;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(repo.name),
      subtitle: Text(repo.description ?? repo.owner, maxLines: 2, overflow: TextOverflow.ellipsis),
      trailing: Text('★ ${repo.stars}', style: Theme.of(context).textTheme.bodySmall),
      onTap: () => context.go('/repos/${repo.path}'),
    );
  }
}

class _Footer extends ConsumerWidget {
  const _Footer({required this.state});

  final ReposState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (state.moreError != null) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(describe(state.moreError!)),
            TextButton(onPressed: () => ref.read(reposProvider.notifier).loadMore(), child: const Text('Try again')),
          ],
        ),
      );
    }
    return const Padding(
      padding: EdgeInsets.all(16),
      child: Center(child: CircularProgressIndicator()),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text, required this.action, required this.onAction});

  final String text;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(text, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onAction, child: Text(action)),
          ],
        ),
      ),
    );
  }
}
