import 'package:featherline/featherline.dart';

import '../github/models.dart';
import '../open_link.dart';
import '../samples.dart';
import '../session/session.dart';
import '../session/session_screens.dart';
import '../texts.dart';
import '../widgets.dart';
import 'issues.dart';

const IssueRef _sampleIssue = IssueRef(RepoRef('puffpuff', 'featherline'), 128);

final Screen1<IssueRef> issueScreen = screenOf<IssueRef>(
  '/repos/:owner/:repo/issues/:number',
  issueView,
  requires: signedIn,
  fromPath: (Map<String, String> path) =>
      IssueRef(RepoRef(path['owner']!, path['repo']!), int.parse(path['number']!)),
  toPath: (IssueRef issue) => {
    'owner': issue.repo.owner,
    'repo': issue.repo.name,
    'number': '${issue.number}',
  },
  examples: [
    example('with comments', signedInOnSamples(), _sampleIssue),
    example('no comments', signedInOnSamples(), const IssueRef(RepoRef('puffpuff', 'featherline'), 121)),
    example('write a comment', signedInOnSamples(), _sampleIssue).then([
      .enter('Write a comment', 'Fixed in the next release.'),
      .tap('Comment'),
      .see('Write a comment'),
    ]),
  ],
);

Widget issueView(IssueRef ref) {
  // The issue, its comments and the draft belong to this visit of the screen.
  final IssueThread thread = keep('thread', () => IssueThread(ref));
  final Account? me = account.data;
  // Read here so the comments load alongside the issue, not after it.
  thread.comments();
  return Page(title: '#${ref.number}', [
    // One loader for the screen: the issue first, then its comments under
    // it, which show their own spinner below the issue if they are slower.
    thread.issue.view(
      (Issue issue) => thread.comments.list(commentRow, header: issueHeader(issue), empty: texts().noComments),
    ),
    Input(thread.draft, label: texts().writeAComment, lines: 2),
    Button(texts().comment, onTap: me == null || thread.draft().trim().isEmpty ? null : () => thread.send(me)),
  ]);
}

/// The issue itself, above its comments.
Widget issueHeader(Issue issue) => Watch(
  () => Column([
    Text(issue.title, kind: .heading),
    Row([
      StatePill(issue),
      Avatar(issue.author, image: issue.authorAvatar, size: 20),
      Text(texts().openedBy(issue.author, ago(issue.createdAt)), kind: .caption),
    ]),
    if (issue.labels.isNotEmpty) Row(wrap: true, [for (final Label label in issue.labels) LabelPill(label)]),
    if (issue.body == null || issue.body!.trim().isEmpty)
      Text(texts().noDescription, color: tokens.muted)
    else
      Markdown(issue.body!, onLink: openLink, names: profileOf),
    Text(texts().comments(issue.comments), kind: .caption),
  ]),
);

Widget commentRow(Comment comment) => Box(fill: .none, padding: .sm, [
  Row([
    Avatar(comment.author, image: comment.authorAvatar, size: 24),
    Text(comment.author, kind: .caption),
    // A comment written offline is marked until it has been sent.
    if (comment.waiting) Badge(texts().waitingToSend) else Text(ago(comment.createdAt), kind: .caption),
  ]),
  Markdown(comment.body, onLink: openLink, names: profileOf),
]);

/// Where `@name` leads in an issue or a comment: that account's page.
String profileOf(String name) => 'https://github.com/$name';
