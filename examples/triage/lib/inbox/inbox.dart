/// The notifications inbox. Logic only.
library;

import 'package:featherline/core.dart';

import '../github/client.dart' as api;
import '../github/models.dart';
import '../session/session.dart';

/// Notifications, newest first, a page at a time. The pages loaded so far
/// are kept on the device, so the inbox opens without a connection.
final threads = session.paged<Thread, String>(
  (String? cursor) => api.fetchThreads(session.key, cursor),
  cache: 'threads',
  shape: threadShape,
);

/// Whether the inbox shows only what has not been read.
final unreadOnly = session.state(false);

/// What the inbox shows.
final shownThreads = computed<List<Thread>>(() {
  final List<Thread> all = threads.data ?? const <Thread>[];
  return unreadOnly() ? <Thread>[for (final Thread t in all) if (t.unread) t] : all;
});

/// How many of the loaded notifications are unread.
final unreadCount = computed<int>(() => (threads.data ?? const <Thread>[]).where((Thread t) => t.unread).length);

final _markRead = session.queued<String>('markRead', (String id) => api.markThreadRead(session.key, id));

/// Marks [thread] as read: at once here, on GitHub when possible.
void markRead(Thread thread) {
  if (!thread.unread) {
    return;
  }
  threads.mutate((List<Thread> all) => <Thread>[for (final Thread t in all) t.id == thread.id ? t.read() : t]);
  _markRead(thread.id);
}
