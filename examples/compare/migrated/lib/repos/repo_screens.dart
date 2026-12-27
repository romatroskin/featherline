import 'package:featherline/featherline.dart';

import '../github/models.dart';
import '../samples.dart';
import '../session/session.dart';
import '../session/session_screens.dart';
import '../texts.dart';
import 'repos.dart';

// --- The list --------------------------------------------------------------

final Screen0 reposScreen = screen(
  '/',
  reposView,
  requires: signedIn,
  examples: [
    example('loaded', signedInOnSamples()),
    example('filtered', signedInOnSamples([repoFilter.withValue('plu')])),
    example('nothing matches', signedInOnSamples([repoFilter.withValue('zzz')])),
    example('empty', signedInOnSamples([repos.withData(const [])])),
    example('loading', signedInOnSamples([repos.pending()])),
    example('failed', signedInOnSamples([repos.failing(const Offline())])),
    example('loading more', signedInOnSamples([repos.loadingMore(sampleFirstPage.take(3).toList())])),
    example('more failed', signedInOnSamples([repos.failingMore(sampleFirstPage.take(3).toList(), const Offline())])),
    example('open one', signedInOnSamples()).then([
      .tap('plume'),
      .see('A gallery of every screen in every state.'),
    ]),
    example('signed out'),
  ],
);

Widget reposView() => Page(
  title: texts().repositories,
  actions: [Button(texts().signOut, kind: .secondary, onTap: signOut)],
  [
    Input(repoFilter, label: texts().filter),
    repos.list(repoRow, where: matchesFilter, empty: texts().noRepositories),
  ],
);

bool matchesFilter(Repo repo) => shownRepos().contains(repo);

Widget repoRow(Repo repo) => Tile(
  repo.name,
  subtitle: repo.description ?? repo.owner,
  trailing: Text('★ ${repo.stars}', kind: .caption),
  onTap: repoScreen.go(repo.path),
);

// --- One repository --------------------------------------------------------

/// Takes `owner/name`.
final Screen1<String> repoScreen = screenOf<String>(
  '/repos/:owner/:name',
  repoView,
  requires: signedIn,
  fromPath: (Map<String, String> path) => '${path['owner']}/${path['name']}',
  toPath: (String path) => {'owner': path.split('/').first, 'name': path.split('/').last},
  examples: [
    example('loaded', signedInOnSamples(), 'puffpuff/plume'),
    example('no description', signedInOnSamples(), 'ana/dotfiles'),
    example('not found', signedInOnSamples(), 'puffpuff/nothing'),
    example(
      'loading',
      signedInOnSamples([kept<Resource<Repo>>('repo', (repo) => [repo.pending()])]),
      'puffpuff/plume',
    ),
    example(
      'failed',
      signedInOnSamples([kept<Resource<Repo>>('repo', (repo) => [repo.failing(const Offline())])]),
      'puffpuff/plume',
    ),
  ],
);

Widget repoView(String path) {
  // Asked for when the screen opens and let go when it closes.
  final Resource<Repo> repo = keep('repo', () => repoAt(path));
  return Page(title: path.split('/').last, [
    repo.view(
      (Repo repo) => Column([
        Text(repo.description ?? texts().noDescription),
        Text('★ ${repo.stars}', kind: .caption),
      ]),
    ),
  ]);
}
