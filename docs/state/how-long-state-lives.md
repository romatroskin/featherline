# How long state lives

Where a piece of state is declared decides how long it lives. There is
nothing to dispose and no setting to choose.

| Lifetime | Declared as | Ends when |
|---|---|---|
| The app | a top-level `final`: `state`, `stored`, `resource` | the app closes |
| A signed-in user | through a scope: `session.state`, `session.resource`, `session.resources`, `session.paged`, `session.queued` | they sign out, or another user signs in |
| A screen or sheet | `keep('name', ...)` in its body | it closes |
| A component | `keep('name', ...)` in its `build` | it leaves the screen |

## The app

```dart
final theme = stored('theme', 'system');
final query = state('');
```

Settings, the language, anything that is not about a person.

## The signed-in user

```dart
final token = secret('token');
final session = scope('session', token.call);

final todos = session.paged(fetchTodos, cache: 'todos', shape: todoShape);
final draft = session.state('');
```

Everything made through the session is fetched only while someone is
signed in. At sign-out it is all forgotten, including what was kept on
the device and writes still waiting to be sent, so one person's data is
never shown to, or sent as, another. No sign-out function lists what to
clear. See [The signed-in user](the-signed-in-user.md).

## One visit of a screen

```dart
Widget issueView(IssueRef ref) {
  final thread = keep('thread', () => threadOf(ref));
  final expanded = keep('expanded', () => state(false));
  ...
}
```

The first build makes it; later builds, and hot reloads, get the same
object. When the screen closes it is let go, and opening the screen
again starts fresh. See
[State that belongs to a screen or a component](state-that-belongs-to-a-screen-or-a-component.md).

## Choosing

Ask who should still see the value later. Everyone who uses the app on
this device: the app. This person, on their next visit: the session,
with `cache:` or `stored`. Nobody, once the screen is closed: `keep`.
The common mistake is a top-level `state` for something about the user;
it survives sign-out and the next person sees it.
