/// A stand-in for GitHub that answers from memory, in GitHub's own JSON.
///
/// Examples, the gallery and the tests put it in place of the network, so
/// every screen can be shown and checked without a token or a connection.
library;

import 'package:featherline/core.dart';

import 'client.dart';

Map<String, Object?> _user(String login, int id) => <String, Object?>{
  'login': login,
  'id': id,
  'avatar_url': 'https://avatars.githubusercontent.com/u/$id?v=4',
};

Map<String, Object?> _repo(int id, String owner, String name, String? description, int stars, String? language, int open, {bool private = false, int pushedDaysAgo = 0}) => <String, Object?>{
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

/// A fixed moment, so examples look the same every time they are checked.
final DateTime sampleNow = DateTime.utc(2027, 1, 15, 12);

String _at(int hoursAgo) => sampleNow.subtract(Duration(hours: hoursAgo)).toIso8601String();

Map<String, Object?> _issue(int number, String title, String author, {String state = 'open', int comments = 0, List<(String, String)> labels = const [], int hoursAgo = 1, bool pull = false, String? body}) => <String, Object?>{
  'number': number,
  'title': title,
  'state': state,
  'user': _user(author, 2000 + author.length),
  'comments': comments,
  'labels': <Object?>[
    for (final (String name, String color) in labels) <String, Object?>{'name': name, 'color': color},
  ],
  'created_at': _at(hoursAgo),
  'body': body,
  if (pull) 'pull_request': <String, Object?>{'url': 'https://api.github.com/repos/x/y/pulls/$number'},
};

Map<String, Object?> _comment(int id, String author, String body, int hoursAgo) => <String, Object?>{
  'id': id,
  'user': _user(author, 2000 + author.length),
  'body': body,
  'created_at': _at(hoursAgo),
};

Map<String, Object?> _thread(String id, String repo, String title, String type, int? number, String reason, {bool unread = true, int hoursAgo = 1}) => <String, Object?>{
  'id': id,
  'repository': <String, Object?>{'full_name': repo},
  'subject': <String, Object?>{
    'title': title,
    'type': type,
    'url': number == null ? null : 'https://api.github.com/repos/$repo/${type == 'PullRequest' ? 'pulls' : 'issues'}/$number',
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
  _repo(1, 'puffpuff', 'featherline', 'A small layer on Flutter, built so people and agents write whole apps with little code.', 1280, 'Dart', 14),
  _repo(2, 'puffpuff', 'plume', 'Every screen of an app, at any size, theme and language.', 342, 'Dart', 3, pushedDaysAgo: 1),
  _repo(3, 'ana-dev', 'dotfiles', null, 12, 'Shell', 0, pushedDaysAgo: 4),
  _repo(4, 'ana-dev', 'notes', 'Private notes and drafts.', 0, null, 1, private: true, pushedDaysAgo: 9),
  _repo(5, 'puffpuff', 'website', 'featherline.puffpuff.dev', 58, 'TypeScript', 6, pushedDaysAgo: 12),
];

final List<Map<String, Object?>> sampleIssuesJson = <Map<String, Object?>>[
  _issue(128, 'Input loses focus when the keyboard language changes', 'leo', comments: 4, labels: [('bug', 'd73a4a'), ('input', 'c5def5')], hoursAgo: 3,
      body: 'Switching the keyboard from English to Spanish while typing closes the keyboard and the field has to be tapped again.\n\nSeen on iOS 26.4 with the example app.'),
  _issue(127, 'Add a date picker', 'mika', comments: 11, labels: [('enhancement', 'a2eeef')], hoursAgo: 30,
      body: 'Forms with a date need one. A sheet with a calendar would fit the rest of the components.'),
  _issue(126, 'feat: styles for Tile and Check', 'ana-dev', comments: 2, labels: [('components', 'bfd4f2')], hoursAgo: 52, pull: true,
      body: 'Draws `Tile` and `Check` from `Style`, like `Button` and `Input`.'),
  _issue(121, 'Document how the outbox orders writes', 'sam', labels: [('documentation', '0075ca'), ('good first issue', '7057ff')], hoursAgo: 190),
  _issue(119, 'Text in a row overflows in Spanish', 'leo', state: 'closed', comments: 3, labels: [('bug', 'd73a4a')], hoursAgo: 400),
];

final List<Map<String, Object?>> sampleCommentsJson = <Map<String, Object?>>[
  _comment(9001, 'mika', 'I can reproduce this on the simulator. It does not happen with a hardware keyboard.', 2),
  _comment(9002, 'ana-dev', 'Thanks. Looks like the field is rebuilt when the locale of the keyboard changes. I will look at it today.', 1),
];

final List<Map<String, Object?>> sampleThreadsJson = <Map<String, Object?>>[
  _thread('t1', 'puffpuff/featherline', 'Input loses focus when the keyboard language changes', 'Issue', 128, 'mention', hoursAgo: 1),
  _thread('t2', 'puffpuff/featherline', 'feat: styles for Tile and Check', 'PullRequest', 126, 'review_requested', hoursAgo: 5),
  _thread('t3', 'puffpuff/plume', 'Show the check report beside each example', 'Issue', 31, 'subscribed', unread: false, hoursAgo: 26),
  _thread('t4', 'puffpuff/featherline', 'v0.3.0', 'Release', null, 'subscribed', unread: false, hoursAgo: 70),
  _thread('t5', 'puffpuff/website', 'Docs: the quick start', 'PullRequest', 12, 'author', unread: false, hoursAgo: 120),
];

/// Every call the stand-in has answered, as `METHOD /path`. Tests read it.
final List<String> sampleCalls = <String>[];

/// Whether the stand-in answers. Switched off, it acts as a lost connection.
final sampleReachable = state(true);

final Set<String> _read = <String>{};

/// Forgets what the stand-in was told, such as which notifications were
/// marked as read. For tests.
void resetSampleServer() {
  _read.clear();
  sampleCalls.clear();
  sampleReachable.set(true);
}

List<Object?> _threads(int from, [int? to]) => <Object?>[
  for (final Map<String, Object?> thread in sampleThreadsJson.sublist(from, to))
    _read.contains(thread['id']) ? <String, Object?>{...thread, 'unread': false} : thread,
];

/// The token the stand-in accepts.
const String sampleToken = 'sample-token';

/// Answers [request] the way GitHub would, from the samples above.
Future<Reply> sampleServer(Request request) async {
  if (!sampleReachable.peek()) {
    throw const NoConnection();
  }
  final String path = request.url.path;
  sampleCalls.add('${request.method} $path');
  if (request.token != sampleToken) {
    return const Reply(401, <String, Object?>{'message': 'Bad credentials'});
  }
  final List<String> parts = path.split('/').where((String s) => s.isNotEmpty).toList();
  if (request.method != 'GET') {
    if (request.method == 'PATCH' && parts.length == 3 && parts[1] == 'threads') {
      _read.add(parts[2]);
    }
    return const Reply(200, null);
  }
  if (path == '/user') {
    return Reply(200, sampleAccountJson);
  }
  if (path == '/notifications') {
    // Two pages, to show loading more.
    final bool second = request.url.queryParameters['page'] == '2';
    return second
        ? Reply(200, _threads(3))
        : Reply(200, _threads(0, 3), 'https://api.github.com/notifications?page=2');
  }
  if (path == '/user/repos') {
    return Reply(200, sampleReposJson);
  }
  if (parts.length == 3 && parts[0] == 'repos') {
    return Reply(200, sampleReposJson.firstWhere((r) => r['full_name'] == '${parts[1]}/${parts[2]}', orElse: () => sampleReposJson.first));
  }
  if (parts.length == 4 && parts[3] == 'issues') {
    final String wanted = request.url.queryParameters['state'] ?? 'open';
    return Reply(200, <Object?>[
      for (final Map<String, Object?> issue in sampleIssuesJson)
        if (wanted == 'all' || issue['state'] == wanted) issue,
    ]);
  }
  if (parts.length == 5 && parts[3] == 'issues') {
    final int? number = int.tryParse(parts[4]);
    for (final Map<String, Object?> issue in sampleIssuesJson) {
      if (issue['number'] == number) {
        return Reply(200, issue);
      }
    }
    return const Reply(404, <String, Object?>{'message': 'Not Found'});
  }
  if (parts.length == 6 && parts[5] == 'comments') {
    return Reply(200, parts[4] == '128' ? sampleCommentsJson : const <Object?>[]);
  }
  return const Reply(404, <String, Object?>{'message': 'Not Found'});
}
