import 'reactive.dart';

/// A way to ask a list to bring one of its items, or its end, into view.
///
/// ```dart
/// final jump = reveal<Comment>();
///
/// ListOf(comments, commentRow, reveal: jump)
///
/// jump(comment);   // scroll to that comment
/// jump.end();      // scroll to the last item
/// ```
///
/// Asking twice for the same item scrolls twice: each call is a new
/// request. A list that loads page by page has one built in:
/// `comments.show(comment)` and `comments.showEnd()`.
class Reveal<T> {
  final Cell<RevealRequest<T>?> _asked = Cell<RevealRequest<T>?>(null);
  int _count = 0;

  /// Asks for [item] to be brought into view.
  void call(T item) => _asked.set(RevealRequest<T>._(++_count, item, false));

  /// Asks for the end of the list to be brought into view.
  void end() => _asked.set(RevealRequest<T>._(++_count, null, true));

  /// The latest request, or null before the first. The list watches it.
  RevealRequest<T>? get request => _asked();
}

/// One request made through a [Reveal].
class RevealRequest<T> {
  const RevealRequest._(this.id, this.item, this.end);

  /// Grows with every request, so a list can tell a new one from one it
  /// has already answered.
  final int id;

  /// The item to show, when the request is not for the end.
  final T? item;

  /// Whether the request is for the end of the list.
  final bool end;
}

/// Makes a [Reveal] for items of type [T].
Reveal<T> reveal<T>() => Reveal<T>();
