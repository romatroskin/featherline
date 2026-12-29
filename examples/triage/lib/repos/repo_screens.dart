import 'package:featherline/featherline.dart';

import '../github/models.dart';
import '../github/sample_server.dart';
import '../icons.dart';
import '../issues/issue_screens.dart';
import '../issues/issues.dart';
import '../samples.dart';
import '../session/session_screens.dart';
import '../texts.dart';
import '../widgets.dart';
import 'repos.dart';

// --- The list --------------------------------------------------------------

final Screen0 reposScreen = screen(
  '/repos',
  reposView,
  requires: signedIn,
  // On a tablet a repository opens beside the list.
  detail: repoScreen,
  examples: [
    example('loaded', signedInOnSamples()),
    example('filtered', signedInOnSamples([repoFilter.withValue('feather')])),
    example('loading', signedInOnSamples([repos.pending()])),
    example('open one', signedInOnSamples()).then([
      .tap('featherline'),
      .see('Input loses focus when the keyboard language changes'),
    ]),
  ],
);

Widget reposView() => Page(title: texts().repositories, [
  Input(repoFilter, label: texts().filter, hint: texts().filterHint),
  repos.list(repoRow, where: matchesFilter, empty: texts().noRepositories),
]);

bool matchesFilter(Repo repo) => shownRepos().contains(repo);

Widget repoRow(Repo repo) => Tile(
  repo.name,
  subtitle: repo.description ?? repo.owner,
  trailing: Text(repoFacts(repo), kind: .caption),
  onTap: repoScreen.go(repo.ref),
  selected: repoScreen.shown() == repo.ref,
);

/// Stars and language in a few characters: `★ 1.3K · Dart`.
String repoFacts(Repo repo) => <String>[
  '★ ${formatCompact(repo.stars)}',
  ?repo.language,
  if (repo.private) texts().private,
].join(' · ');

// --- One repository --------------------------------------------------------

final Screen1<RepoRef> repoScreen = screenOf<RepoRef>(
  '/repos/:owner/:repo',
  repoView,
  requires: signedIn,
  fromPath: (Map<String, String> path) =>
      RepoRef(path['owner']!, path['repo']!),
  toPath: (RepoRef repo) => {'owner': repo.owner, 'repo': repo.name},
  examples: [
    example(
      'open issues',
      signedInOnSamples(),
      const RepoRef('puffpuff', 'featherline'),
    ),
    example(
      'show closed',
      signedInOnSamples(),
      const RepoRef('puffpuff', 'featherline'),
    ).then([
      .tap('Closed'),
      .see('Text in a row overflows in Spanish'),
      .gone('Add a date picker'),
    ]),
    example(
      'star it',
      signedInOnSamples(),
      const RepoRef('puffpuff', 'featherline'),
    ).then([.tap('Star'), .see('Unstar')]),
    // The sample user has starred this one already.
    example('starred', signedInOnSamples(), const RepoRef('puffpuff', 'plume')),
    // The star is the screen's own state, made when it opens; `kept` reaches
    // it by the name the screen keeps it under.
    example(
      'star not known yet',
      signedInOnSamples([
        kept<RepoStar>('star', (star) => [star.starred.pending()]),
      ]),
      const RepoRef('puffpuff', 'featherline'),
    ),
    example(
      'issues failed',
      signedInOnSamples([
        kept<RepoIssues>(
          'issues',
          (issues) => [issues.list.failing(const Offline())],
        ),
      ]),
      const RepoRef('puffpuff', 'featherline'),
    ),
    example(
      'search',
      signedInOnSamples(),
      const RepoRef('puffpuff', 'featherline'),
    ).then([
      .enter('Search', 'IN'),
      .see('Input loses focus when the keyboard language changes'),
      .gone('Add a date picker'),
      // The text stays while the filter changes, and both narrow the list.
      .tap('Closed'),
      .see('Text in a row overflows in Spanish'),
      .tap('All'),
      .see('Input loses focus when the keyboard language changes'),
      .see('Text in a row overflows in Spanish'),
      .gone('Add a date picker'),
    ]),
    example(
      'search finds nothing',
      signedInOnSamples(),
      const RepoRef('puffpuff', 'featherline'),
    ).then([
      .enter('Search', 'zebra'),
      .see('No title contains that text'),
      .gone('Nothing here'),
      .gone('Search further'),
      .enter('Search', ''),
      .see('Add a date picker'),
    ]),
    example(
      'nothing found so far',
      signedInOnSamples([
        kept<RepoIssues>(
          'issues',
          (issues) => [
            issues.search.withValue('zebra'),
            issues.list.withData([
              for (final json in sampleIssuesJson) issueShape.fromJson(json),
            ], hasMore: true),
          ],
        ),
      ]),
      const RepoRef('puffpuff', 'featherline'),
    ).then([.see('Nothing found so far'), .see('Search further')]),
    example(
      'take the star away',
      signedInOnSamples(),
      const RepoRef('puffpuff', 'plume'),
    ).then([.tap('Unstar'), .see('Star'), .gone('Unstar')]),
  ],
);

Widget repoView(RepoRef repo) {
  // The list belongs to this visit of the screen.
  final RepoIssues issues = keep('issues', () => RepoIssues(repo));
  final RepoStar star = keep('star', () => RepoStar(repo));
  return Page(title: repo.name, [
    // One scroll: the owner, the star, the filter and the search move away with the
    // issues, leaving the screen to the list.
    Scroll(onRefresh: issues.list.reload, [
      Text(repo.owner, kind: .caption),
      starButton(star),
      Segments(
        issues.filter,
        label: texts().show,
        options: {
          IssueFilter.open: texts().open,
          IssueFilter.closed: texts().closed,
          IssueFilter.all: texts().all,
        },
      ),
      Input(
        issues.search,
        label: texts().searchIssues,
        hint: texts().searchIssuesHint,
      ),
      issues.list.list(
        (Issue issue) => issueRow(repo, issue),
        where: issues.matches,
        empty: issues.nothingFound
            ? texts().noMatchingIssues
            : texts().noIssues,
      ),
    ]),
  ]);
}

/// Stars the repository or takes the star away. It cannot be pressed until
/// it is known which of the two applies.
Widget starButton(RepoStar star) {
  final bool? starred = star.starred.data;
  return Button(
    starred ?? false ? texts().unstar : texts().star,
    kind: .secondary,
    onTap: starred == null ? null : star.toggle,
  );
}

Widget issueRow(RepoRef repo, Issue issue) => Tile(
  issue.title,
  subtitle:
      '#${issue.number} · ${texts().openedBy(issue.author, ago(issue.createdAt))}',
  leading: IssueIcon(issue),
  trailing: issue.comments == 0
      ? null
      : Row(gap: .xs, [
          Icon(AppIcons.comments, size: 14, color: tokens.muted),
          Text('${issue.comments}', kind: .caption),
        ]),
  onTap: issueScreen.go(IssueRef(repo, issue.number)),
);
