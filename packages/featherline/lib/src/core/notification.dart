/// Notifications the app schedules itself. Pure Dart: no Flutter imports.
library;

import 'permission.dart';
import 'reactive.dart';
import 'storage.dart';

/// One notification: shown now, or at [at].
class const Notice({
  // ignore: public_member_api_docs, the class comment is the constructor's too
  /// What identifies this notice, to replace or cancel it later.
  required final String id,

  /// The first line.
  required final String title,

  /// The text under the title.
  final String? body,

  /// When to show it; null shows it now.
  final DateTime? at,

  /// The path of the screen a tap opens.
  final String? open,
}) {
  /// This notice as JSON, as it is kept on the device.
  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'title': title,
    'body': ?body,
    'at': ?at?.toUtc().toIso8601String(),
    'open': ?open,
  };

  /// Reads a notice from the JSON that [toJson] wrote.
  static Notice fromJson(Object? json) {
    final Map<String, Object?> map = (json! as Map<Object?, Object?>).cast<String, Object?>();
    final Object? at = map['at'];
    return Notice(
      id: map['id']! as String,
      title: map['title']! as String,
      body: map['body'] as String?,
      at: at == null ? null : DateTime.parse(at as String).toLocal(),
      open: map['open'] as String?,
    );
  }

  @override
  String toString() => 'Notice($id, $title${at == null ? '' : ', at $at'})';
}

/// Hands notifications to the system. `featherline_notifications` provides
/// the device's own; tests, examples and previews use a [MemoryNotifier].
abstract interface class Notifier {
  /// Shows [notice] now, or schedules it when it has a time. A notice with
  /// the id of an earlier one replaces it.
  Future<void> post(Notice notice);

  /// Removes the notice with [id], shown or scheduled.
  Future<void> cancel(String id);

  /// Removes every notice.
  Future<void> cancelAll();
}

/// A stand-in for the system that remembers what it was given.
class MemoryNotifier implements Notifier {
  /// Every notice that is shown or scheduled, by id.
  final Map<String, Notice> posted = <String, Notice>{};

  @override
  Future<void> post(Notice notice) async => posted[notice.id] = notice;

  @override
  Future<void> cancel(String id) async => posted.remove(id);

  @override
  Future<void> cancelAll() async => posted.clear();

  /// Acts as if the user tapped the notice with [id].
  void tap(String id) => noticeTapped(posted[id]?.open);
}

Notifier _notifier = MemoryNotifier();
int _unnamed = 0;
void Function(String path)? _opener;
String? _waitingToOpen;

final Stored<List<Notice>> _scheduled = stored<List<Notice>>(
  '_notices',
  const <Notice>[],
  toJson: (List<Notice> all) => <Object?>[for (final Notice n in all) n.toJson()],
  fromJson: (Object? json) => <Notice>[for (final Object? n in json! as List<Object?>) Notice.fromJson(n)],
);

/// The notifier in use.
Notifier get activeNotifier => _notifier;

/// Starts handing notifications to [notifier]. `useDeviceNotifications` in
/// `featherline_notifications` calls this; call it yourself only in tests.
void useNotifier(Notifier notifier) => _notifier = notifier;

/// Notices that are scheduled and not yet due, soonest first.
List<Notice> scheduledNotices({DateTime? now}) {
  final DateTime moment = now ?? DateTime.now();
  return <Notice>[
    for (final Notice n in _scheduled())
      if (n.at!.isAfter(moment)) n,
  ]..sort((Notice a, Notice b) => a.at!.compareTo(b.at!));
}

/// Shows a notification now, or at [at].
///
/// ```dart
/// await notify('Buy milk', body: 'Oat, two cartons.', at: tomorrowAt9, id: 'todo-1', open: '/todos/1');
/// ```
///
/// Give it an [id] to replace or cancel it later. [open] is the path of the
/// screen to show when the user taps it.
///
/// The first call asks the user for permission. Answers false, and shows
/// nothing, when the user has not allowed notifications or [at] has passed.
Future<bool> notify(String title, {String? body, DateTime? at, String? id, String? open}) async {
  // An example or a check is running: nothing may reach the system.
  if (isJournaling) {
    return true;
  }
  if (at != null && !at.isAfter(DateTime.now())) {
    return false;
  }
  final Permission allowed = permission(PermissionKind.notifications);
  if (!allowed.allowed && !(await allowed.request()).allowed) {
    return false;
  }
  final notice = Notice(id: id ?? 'notice-${++_unnamed}', title: title, body: body, at: at, open: open);
  await _notifier.post(notice);
  _scheduled.set(<Notice>[
    for (final Notice n in _scheduled.peek())
      if (n.id != notice.id && n.at!.isAfter(DateTime.now())) n,
    if (at != null) notice,
  ]);
  return true;
}

/// Removes the notification with [id], whether shown or still scheduled.
Future<void> cancelNotice(String id) async {
  if (isJournaling) {
    return;
  }
  await _notifier.cancel(id);
  _scheduled.set(<Notice>[
    for (final Notice n in _scheduled.peek())
      if (n.id != id) n,
  ]);
}

/// Removes every notification.
Future<void> cancelAllNotices() async {
  if (isJournaling) {
    return;
  }
  await _notifier.cancelAll();
  _scheduled.set(const <Notice>[]);
}

/// Tells the app the user tapped a notification that opens [path]. A
/// [Notifier] calls this. If the app is not showing yet, the path is kept
/// and opened once it is.
void noticeTapped(String? path) {
  if (path == null || path.isEmpty) {
    return;
  }
  final void Function(String path)? opener = _opener;
  if (opener == null) {
    _waitingToOpen = path;
  } else {
    opener(path);
  }
}

/// Says how to open a path, and opens the one that was waiting, if any. The
/// app root calls this; pass null when the app goes away.
void onNoticeTapped(void Function(String path)? opener) {
  _opener = opener;
  final String? waiting = _waitingToOpen;
  if (opener != null && waiting != null) {
    _waitingToOpen = null;
    opener(waiting);
  }
}
