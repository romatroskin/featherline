/// Putting things back to how they started. Pure Dart.
library;

import 'form.dart';
import 'outbox.dart';
import 'keyed.dart';
import 'paged.dart';
import 'reactive.dart';
import 'resource.dart';

/// Puts each of [things] back to how it started. Signing out is the usual
/// reason:
///
/// ```dart
/// void signOut() => resetAll([token, profile, expenses, draft, outbox]);
/// ```
///
/// * state, a form field: its first value
/// * saved state, a secret: its first value, and what was saved is forgotten
/// * a resource, a paged list: no data, also none kept on the device;
///   fetched again when next shown
/// * resources by key: every one let go, with what each kept on the device
/// * a form: every field, and its error
/// * the outbox: nothing waiting, nothing refused
/// * a queued write: none of its kind waiting or refused
///
/// The list is written out on purpose. It says in one place what belongs to
/// the user, and nothing is reset that is not named.
void resetAll(List<Object> things) {
  batch(() {
    for (final Object thing in things) {
      switch (thing) {
        case Cell<Object?>():
          thing.reset();
        case Resource<Object?>():
          thing.reset();
        case Paged<Object?, Object?>():
          thing.reset();
        case Resources<Object?, Object?>():
          thing.reset();
        case FormGroup():
          thing.reset();
        case Outbox():
          thing.reset();
        case Queued<Object?>():
          thing.clear();
        default:
          throw ArgumentError(
            'resetAll cannot reset a ${thing.runtimeType}. It takes state, saved state, secrets, '
            'resources, resources by key, paged lists, forms, queued writes and the outbox.',
          );
      }
    }
  });
}
