# The signed-in user

```dart
final token = secret('token');
final session = scope('session', token.call);

final repos = session.paged(fetchRepos, cache: 'repos', shape: repoShape);
final profile = session.resource(() => api.me(session.key));
final draft = session.stored('draft', '');
final filter = session.state(Filter.all);
final star = session.queued('star', (int id) => api.star(session.key, id));

final signedIn = guard(() => session.isOpen, orElse: signIn);
```

A scope is the time someone is signed in. Its key says who; null means
nobody. Everything made through it belongs to that user:

* Resources and paged lists are not fetched while nobody is signed in, so
  no fetch function checks for a token.
* When the user signs out, or a different one signs in, all of it is
  reset: state to its first value, data dropped, what was saved or kept on
  the device forgotten, waiting writes discarded unsent.
* `session.key` is the token, for calls to the server.

Signing out is `token.clear()`. No file lists what to reset, and features
import the session, never the other way round. `session.own(thing)` adds
anything else that can be reset, such as a form.

For a one-off reset without a scope there is `resetAll([...])`.
