import 'package:featherline/featherline.dart';

import '../github/models.dart';
import '../issues/issue_screens.dart';
import '../samples.dart';
import '../session/session_screens.dart';
import '../texts.dart';
import '../widgets.dart';
import 'inbox.dart';

final Screen0 inboxScreen = screen(
  '/inbox',
  inboxView,
  requires: signedIn,
  examples: [
    example('loaded', signedInOnSamples()),
    example('unread only', signedInOnSamples([unreadOnly.withValue(true)])),
    example('loading', signedInOnSamples([threads.pending()])),
    example('failed', signedInOnSamples([threads.failing('No connection')])),
    example('open a notification', signedInOnSamples()).then([
      .tap('Input loses focus when the keyboard language changes'),
      .see('#128'),
    ]),
  ],
);

Widget inboxView() => Page(title: texts().inbox, [
  Row([
    Switch(unreadOnly(), label: texts().unreadOnly, onChanged: unreadOnly.set),
    Text(texts().unreadOnly),
  ]),
  threads.list(
    threadRow,
    where: (Thread thread) => !unreadOnly() || thread.unread,
    empty: unreadOnly() ? texts().nothingUnread : texts().inboxEmpty,
    // Newest first, so each day's notifications are together.
    section: (Thread thread) => dayOf(thread.updatedAt),
  ),
]);

Widget threadRow(Thread thread) => Tile(
  thread.title,
  subtitle:
      '${thread.repo} · ${texts().reason(thread.reason)} · ${ago(thread.updatedAt)}',
  leading: UnreadDot(thread.unread),
  onTap: () => openThread(thread),
);

void openThread(Thread thread) {
  markRead(thread);
  final IssueRef? issue = thread.issue;
  if (issue == null) {
    alert(texts().cannotOpenHere, detail: texts().cannotOpenDetail);
  } else {
    issueScreen.open(issue);
  }
}
