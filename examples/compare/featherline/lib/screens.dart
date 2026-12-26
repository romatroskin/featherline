import 'package:featherline/featherline.dart';

import 'logic.dart';
import 'samples.dart';

final Guard signedIn = guard(() => session.isOpen, orElse: signInScreen);

final Screen0 signInScreen = screen(
  '/sign-in',
  signInView,
  examples: [
    example('empty'),
    example('nothing pasted').then([.tap('Sign in'), .see('Paste your token')]),
  ],
);

Widget signInView() => Page(title: 'Sign in to GitHub', [
  Input(tokenField, label: 'Token', kind: .password),
  if (signInProblem() case final String problem) Text(problem, color: tokens.danger),
  Button('Sign in', onTap: signInForm.action),
]);

final Screen0 home = screen(
  '/',
  reposView,
  requires: signedIn,
  examples: [
    example('loaded', signedInOnSamples()),
    example('filtered', signedInOnSamples([filter.withValue('feather')])),
    example('loading', signedInOnSamples([repos.pending()])),
    example('failed', signedInOnSamples([repos.failing(const Offline())])),
    example('empty', signedInOnSamples([repos.withData(const [])])),
    example('signed out'),
  ],
);

Widget reposView() => Page(
  title: 'Repositories',
  actions: [Button('Sign out', onTap: signOut)],
  [Input(filter, label: 'Filter'), repos.list(repoRow, where: matchesFilter, empty: 'No repositories')],
);

Widget repoRow(Repo repo) => Tile(
  repo.name,
  subtitle: repo.description ?? repo.owner,
  trailing: Text('★ ${repo.stars}', kind: .caption),
  onTap: repoScreen.go(repo.path),
);

final Screen1<String> repoScreen = screenOf<String>(
  '/repos/:owner/:name',
  repoView,
  requires: signedIn,
  fromPath: (Map<String, String> path) => '${path['owner']}/${path['name']}',
  toPath: (String path) => {'owner': path.split('/').first, 'name': path.split('/').last},
  examples: [
    example('loaded', signedInOnSamples(), 'puffpuff/featherline'),
    example('missing', signedInOnSamples(), 'puffpuff/nothing'),
  ],
);

Widget repoView(String path) {
  final Resource<Repo> repo = keep('repo', () => repoAt(path));
  return Page(title: path.split('/').last, [
    repo.view(
      (Repo repo) => Column([Text(repo.description ?? 'No description'), Text('★ ${repo.stars}', kind: .caption)]),
    ),
  ]);
}

final List<Screen> allScreens = <Screen>[home, signInScreen, repoScreen];
