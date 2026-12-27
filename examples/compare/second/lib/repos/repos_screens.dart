import 'package:featherline/featherline.dart';

import '../github/models.dart';
import '../github/stand_in.dart';
import '../samples.dart';
import '../session/session_screens.dart';
import '../session/session.dart';
import '../texts.dart';
import 'repos.dart';

final reposScreen = screen('/', reposView, requires: signedIn, examples: [
  example('loaded', signedInOnSamples([repos.withData(sampleRepos.take(30).toList(), hasMore: true)])),
  example('last page', signedInOnSamples([repos.withData(sampleRepos.take(3).toList(), hasMore: false)])),
  example('empty', signedInOnSamples([repos.withData(const [], hasMore: false)])),
  example('loading', signedInOnSamples([repos.pending()])),
  example('failed', signedInOnSamples([repos.failing()])),
  example('loading more', signedInOnSamples([repos.loadingMore(sampleRepos.take(3).toList())])),
  example('failed to load more', signedInOnSamples([repos.failingMore(sampleRepos.take(3).toList())])),
  example('filtered', signedInOnSamples([repos.withData(sampleRepos.take(30).toList(), hasMore: true)])).then([
    .enter('Filter', 'plu'),
    .see('plume'),
    .gone('featherline'),
  ]),
  example('filter finds nothing', signedInOnSamples([repos.withData(sampleRepos.take(3).toList(), hasMore: false)]))
      .then([.enter('Filter', 'zzz'), .see('No repositories')]),
]);

Widget reposView() => Page(
  title: texts().repositories,
  actions: [Button(texts().signOut, onTap: signOut, kind: .secondary)],
  [
    Input(filter, label: texts().filter),
    repos.list(repoRow, where: matchesFilter, empty: texts().noRepositories),
  ],
);

Widget repoRow(Repo repo) => Tile(
  repo.name,
  subtitle: repo.description ?? repo.owner,
  trailing: Text(texts().stars(repo.stars), kind: .caption),
  onTap: repoScreen.go(repo.path),
);

final repoScreen = screenOf<String>(
  '/repos/:owner/:name',
  repoView,
  requires: signedIn,
  fromPath: (p) => '${p['owner']!}/${p['name']!}',
  toPath: (path) => {'owner': path.split('/').first, 'name': path.split('/').last},
  examples: [
    example('loaded', signedInOnSamples([kept<Resource<Repo>>('repo', (made) => [made.withData(sampleRepos[1])])]), 'puffpuff/plume'),
    example('no description', signedInOnSamples([kept<Resource<Repo>>('repo', (made) => [made.withData(sampleRepos[2])])]), 'ana/dotfiles'),
    example('loading', signedInOnSamples([kept<Resource<Repo>>('repo', (made) => [made.pending()])]), 'puffpuff/plume'),
    example('failed', signedInOnSamples([kept<Resource<Repo>>('repo', (made) => [made.failing()])]), 'puffpuff/plume'),
    example('from the stand-in', signedInOnSamples(), 'puffpuff/plume').then([
      .see('A gallery of every screen in every state.'),
    ]),
  ],
);

Widget repoView(String path) {
  final repo = keep('repo', () => repoAt(path));
  return Page(title: path.split('/').last, [
    repo.view((value) => Column([
      Text(value.description ?? texts().noDescription),
      Text(texts().stars(value.stars), kind: .caption),
    ])),
  ]);
}
