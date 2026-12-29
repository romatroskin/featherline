/// A stand-in for GitHub that answers from memory, in GitHub's own JSON.
///
/// Examples, the gallery and the tests put it in place of the network, so
/// every screen can be shown and checked without a token or a connection.
library;

import 'package:featherline/core.dart';

Map<String, Object?> _user(String login, int id) => <String, Object?>{
  'login': login,
  'id': id,
  'avatar_url': 'https://avatars.githubusercontent.com/u/$id?v=4',
};

Map<String, Object?> _repo(
  int id,
  String owner,
  String name,
  String? description,
  int stars,
  String? language,
  int open, {
  bool private = false,
  int pushedDaysAgo = 0,
}) => <String, Object?>{
  'id': id,
  'name': name,
  'full_name': '$owner/$name',
  'owner': _user(owner, 1000 + id),
  'description': description,
  'stargazers_count': stars,
  'language': language,
  'open_issues_count': open,
  'private': private,
  'pushed_at': _at(pushedDaysAgo * 24),
};

// Times are counted back from now, so "3h" and "2d" read true whenever the
// samples are shown.
String _at(int hoursAgo) => DateTime.now()
    .toUtc()
    .subtract(Duration(hours: hoursAgo, minutes: 7))
    .toIso8601String();

Map<String, Object?> _issue(
  int number,
  String title,
  String author, {
  String state = 'open',
  int comments = 0,
  List<(String, String)> labels = const [],
  int hoursAgo = 1,
  bool pull = false,
  String? body,
}) => <String, Object?>{
  'number': number,
  'title': title,
  'state': state,
  'user': _user(author, 2000 + author.length),
  'comments': comments,
  'labels': <Object?>[
    for (final (String name, String color) in labels)
      <String, Object?>{'name': name, 'color': color},
  ],
  'created_at': _at(hoursAgo),
  'body': body,
  if (pull)
    'pull_request': <String, Object?>{
      'url': 'https://api.github.com/repos/x/y/pulls/$number',
    },
};

Map<String, Object?> _comment(
  int id,
  String author,
  String body,
  int hoursAgo,
) => <String, Object?>{
  'id': id,
  'user': _user(author, 2000 + author.length),
  'body': body,
  'created_at': _at(hoursAgo),
};

Map<String, Object?> _thread(
  String id,
  String repo,
  String title,
  String type,
  int? number,
  String reason, {
  bool unread = true,
  int hoursAgo = 1,
}) => <String, Object?>{
  'id': id,
  'repository': <String, Object?>{'full_name': repo},
  'subject': <String, Object?>{
    'title': title,
    'type': type,
    'url': number == null
        ? null
        : 'https://api.github.com/repos/$repo/${type == 'PullRequest' ? 'pulls' : 'issues'}/$number',
  },
  'reason': reason,
  'unread': unread,
  'updated_at': _at(hoursAgo),
};

final Map<String, Object?> sampleAccountJson = <String, Object?>{
  ..._user('ana-dev', 4242),
  'name': 'Ana Torres',
  'public_repos': 23,
  'followers': 481,
};

final List<Map<String, Object?>> sampleReposJson = <Map<String, Object?>>[
  _repo(
    1,
    'puffpuff',
    'featherline',
    'A small layer on Flutter, built so people and agents write whole apps with little code.',
    1280,
    'Dart',
    14,
  ),
  _repo(
    2,
    'puffpuff',
    'plume',
    'Every screen of an app, at any size, theme and language.',
    342,
    'Dart',
    3,
    pushedDaysAgo: 1,
  ),
  _repo(3, 'ana-dev', 'dotfiles', null, 12, 'Shell', 0, pushedDaysAgo: 4),
  _repo(
    4,
    'ana-dev',
    'notes',
    'Private notes and drafts.',
    0,
    null,
    1,
    private: true,
    pushedDaysAgo: 9,
  ),
  _repo(
    5,
    'puffpuff',
    'website',
    'featherline.puffpuff.dev',
    58,
    'TypeScript',
    6,
    pushedDaysAgo: 12,
  ),
];

/// Sample texts in markdown, as people write them on GitHub.
const String _focusIssueBody = '''
## What happens

Switching the keyboard from English to Spanish while typing **closes the keyboard**, and the field has to be tapped again.

## Steps

1. Open the example app and tap *Search*
2. Type a few letters
3. Switch the keyboard language

## Where

- [x] iOS 26.4, simulator
- [x] iOS 26.4, iPhone 16 Pro
- [ ] Android

```dart
final query = state('');
Input(query, label: 'Search')
```

More in [the notes on focus](https://featherline.puffpuff.dev/focus).
''';

const String _stylesPullBody = '''
Draws `Tile` and `Check` from `Style`, like `Button` and `Input`.

| Component | Before | After |
|---|---|---|
| `Tile` | fixed | `Styles.tile` |
| `Check` | fixed | `Styles.check` |

Closes https://github.com/puffpuff/featherline/issues/127.
''';

final List<Map<String, Object?>> sampleIssuesJson = <Map<String, Object?>>[
  _issue(
    128,
    'Input loses focus when the keyboard language changes',
    'leo',
    comments: 4,
    labels: [('bug', 'd73a4a'), ('input', 'c5def5')],
    hoursAgo: 3,
    body: _focusIssueBody,
  ),
  _issue(
    127,
    'Add a date picker',
    'mika',
    comments: 11,
    labels: [('enhancement', 'a2eeef')],
    hoursAgo: 30,
    body: 'Forms with a date need one. A sheet with a calendar would fit the rest of the components.',
  ),
  _issue(
    126,
    'feat: styles for Tile and Check',
    'ana-dev',
    comments: 2,
    labels: [('components', 'bfd4f2')],
    hoursAgo: 52,
    pull: true,
    body: _stylesPullBody,
  ),
  _issue(
    121,
    'Document how the outbox orders writes',
    'sam',
    labels: [('documentation', '0075ca'), ('good first issue', '7057ff')],
    hoursAgo: 190,
  ),
  _issue(
    119,
    'Text in a row overflows in Spanish',
    'leo',
    state: 'closed',
    comments: 3,
    labels: [('bug', 'd73a4a')],
    hoursAgo: 400,
  ),
];

final List<Map<String, Object?>> sampleCommentsJson = <Map<String, Object?>>[
  _comment(
    9001,
    'mika',
    'I can reproduce this on the simulator. It does not happen with a hardware keyboard.',
    2,
  ),
  _comment(
    9002,
    'ana-dev',
    'Thanks. Looks like the field is **rebuilt** when the locale of the keyboard changes, the same cause as in https://github.com/puffpuff/featherline/issues/119.\n\n> It does not happen with a hardware keyboard.\n\nThat fits: `didChangeLocales` only fires for the software one. I will look at it today.',
    1,
  ),
];

final List<Map<String, Object?>> sampleThreadsJson = <Map<String, Object?>>[
  _thread(
    't1',
    'puffpuff/featherline',
    'Input loses focus when the keyboard language changes',
    'Issue',
    128,
    'mention',
    hoursAgo: 1,
  ),
  _thread(
    't2',
    'puffpuff/featherline',
    'feat: styles for Tile and Check',
    'PullRequest',
    126,
    'review_requested',
    hoursAgo: 5,
  ),
  _thread(
    't3',
    'puffpuff/plume',
    'Show the check report beside each example',
    'Issue',
    31,
    'subscribed',
    unread: false,
    hoursAgo: 26,
  ),
  _thread(
    't4',
    'puffpuff/featherline',
    'v0.3.0',
    'Release',
    null,
    'subscribed',
    unread: false,
    hoursAgo: 70,
  ),
  _thread(
    't5',
    'puffpuff/website',
    'Docs: the quick start',
    'PullRequest',
    12,
    'author',
    unread: false,
    hoursAgo: 120,
  ),
];

/// The token the stand-in accepts.
const String sampleToken = 'sample-token';

final Set<String> _read = <String>{};

/// The repositories the sample user has starred before doing anything.
const Set<String> _starredAtFirst = <String>{'puffpuff/plume'};

final Set<String> _starred = <String>{..._starredAtFirst};

/// The repositories, each counting the sample user's star as it is now.
List<Object?> _repos() => <Object?>[
  for (final Map<String, Object?> repo in sampleReposJson)
    <String, Object?>{
      ...repo,
      'stargazers_count':
          (repo['stargazers_count']! as int) +
          (_starred.contains(repo['full_name']) ? 1 : 0) -
          (_starredAtFirst.contains(repo['full_name']) ? 1 : 0),
    },
];

const Reply _notFound = Reply(404, <String, Object?>{'message': 'Not Found'});

/// Answers about a star as GitHub does: nothing with 204, or 404 for a
/// repository that is not there.
Object? Function(StubCall call) _star(Reply Function(String fullName) answer) =>
    _signedIn((StubCall call) {
      final String fullName = '${call.path['owner']}/${call.path['repo']}';
      return sampleReposJson.any(
            (Map<String, Object?> repo) => repo['full_name'] == fullName,
          )
          ? answer(fullName)
          : _notFound;
    });

List<Object?> _threads(int from, [int? to]) => <Object?>[
  for (final Map<String, Object?> thread in sampleThreadsJson.sublist(from, to))
    _read.contains(thread['id'])
        ? <String, Object?>{...thread, 'unread': false}
        : thread,
];

/// Lets a call through only with the sample token, as GitHub would.
Object? Function(StubCall call) _signedIn(
  Object? Function(StubCall call) answer,
) =>
    (StubCall call) =>
        call.request.headers['authorization'] == 'Bearer $sampleToken'
        ? answer(call)
        : const Reply(401, <String, Object?>{'message': 'Bad credentials'});

/// The stand-in server: GitHub's routes, answered from the samples above.
final Stub sample = stub({
  'GET /user': _signedIn((call) => sampleAccountJson),
  // Two pages, to show loading more.
  'GET /notifications': _signedIn(
    (call) => call.query('page') == '2'
        ? _threads(3)
        : Reply(200, _threads(0, 3), const {
            'link': '<https://api.github.com/notifications?page=2>; rel="next"',
          }),
  ),
  'PATCH /notifications/threads/:id': _signedIn((call) {
    _read.add(call.path['id']!);
    return null;
  }),
  'GET /user/repos': _signedIn((call) => _repos()),
  'GET /user/starred/:owner/:repo': _star(
    (String fullName) =>
        _starred.contains(fullName) ? const Reply(204) : _notFound,
  ),
  'PUT /user/starred/:owner/:repo': _star((String fullName) {
    _starred.add(fullName);
    return const Reply(204);
  }),
  'DELETE /user/starred/:owner/:repo': _star((String fullName) {
    _starred.remove(fullName);
    return const Reply(204);
  }),
  'GET /repos/:owner/:repo/issues': _signedIn(
    (call) => <Object?>[
      for (final Map<String, Object?> issue in sampleIssuesJson)
        if (call.query('state') == 'all' ||
            issue['state'] == (call.query('state') ?? 'open'))
          issue,
    ],
  ),
  'GET /repos/:owner/:repo/issues/:number': _signedIn(
    (call) =>
        sampleIssuesJson
            .where((issue) => '${issue['number']}' == call.path['number'])
            .firstOrNull ??
        const Reply(404, <String, Object?>{'message': 'Not Found'}),
  ),
  'GET /repos/:owner/:repo/issues/:number/comments': _signedIn(
    (call) =>
        call.path['number'] == '128' ? sampleCommentsJson : const <Object?>[],
  ),
  'POST /repos/:owner/:repo/issues/:number/comments': _signedIn(
    (call) => Reply(201, call.body),
  ),
});

/// Forgets what the stand-in was told, such as which notifications were
/// marked as read and which repositories were starred. For tests.
void resetSampleServer() {
  _read.clear();
  _starred
    ..clear()
    ..addAll(_starredAtFirst);
  sample.reset();
}
