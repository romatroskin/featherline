# Moving an existing app to Featherline

For an app built with Riverpod, Bloc or Provider, dio or http, go_router
and Material. Written for people and for agents. Read
[`packages/featherline/AGENTS.md`](packages/featherline/AGENTS.md) first:
it says how a Featherline app is written; this says how to get there.

## Before you start

```sh
dart run featherline_check:survey
```

Run it in the app's folder. It reads the code and prints which packages
go, how much state, networking and routing there is to move, and which
widgets have no Featherline component yet. Those last ones decide whether
a screen can move now.

## The order that keeps the app working

Move one feature at a time, and inside a feature move the logic before
the screen. The app runs, and its tests pass, after every step.

1. **Pin down what the feature does.** Write tests of its behaviour
   against the code as it is: what loads, what a failure shows, what a
   write changes, what sign-out forgets. Name them by behaviour, not by
   class. These tests are the safety net; without them, stop.
2. **Move the logic.** Models, server calls, state. Import
   `package:featherline/core.dart` only.
3. **Make the same tests pass** against the new logic. Their set-up
   changes; what they assert must not.
4. **Move the screen**, give it examples, and run the check.
5. **Delete the old code and its packages** once nothing imports them.

The logic half of Featherline has no UI in it, so after step 3 the old
Material screen can read the new logic through `Watch(() => ...)` and
stay as it is. A screen that needs a widget Featherline lacks can stay
that way for good.

## What becomes what

### A model and its JSON

```dart
// Before: a class with fromJson and toJson, written or generated.
factory Repo.fromJson(Map<String, dynamic> json) => Repo(
  id: json['id'] as int,
  owner: (json['owner'] as Map<String, dynamic>)['login'] as String,
);

// After: the class stays; one shape says both directions.
final repoShape = shape<Repo>(Repo.new, {
  'id': (r) => r.id,
  'owner.login': (r) => r.owner,
});
```

A shape needs a constructor that takes the fields in order. If the class
has only named parameters, pass a function: `shape<Repo>((int id, String
owner) => Repo(id: id, owner: owner), {...})`. Delete the `part` lines
and the generated files.

### The server client

```dart
// Before: a Dio with a base URL, an interceptor that adds the token and
// another that signs out on 401, and error mapping at each call.

// After
final server = api('https://api.example.com',
  headers: () => {if (session.isOpen) 'Authorization': 'Bearer ${session.key}'},
  onUnauthorized: signOut);

Future<Repo> fetchRepo(String path) => server.get('/repos/$path', shape: repoShape);
```

Errors arrive as `Offline`, `Unauthorized` and `ServerError`. Not there
yet: cancelling a request, uploads with progress, retry rules of your own.

### State

| Before | After |
|---|---|
| `StateProvider`, a `Notifier` holding a value | `final x = state(...)`, changed with `x.set(...)` in plain functions |
| a `Provider` computed from others | `computed(() => ...)` |
| `FutureProvider`, `AsyncNotifier` | `resource(() => fetch())` |
| a notifier with pages, `loadMore`, `refresh` | `paged((cursor) => fetchPage(cursor))` |
| a cache class over shared_preferences or Hive | `cache: 'name', shape: ...` on the resource or list |
| `ref.listen(...)` | `effect(() { ... })` |
| `.family` | `keep('name', () => ...)` in the screen that has the argument |
| `.autoDispose` | `keep`: it is let go when its screen closes |
| `ref.invalidate(x)` | `x.reload()` |
| a Bloc: events in, states out | functions in, `state` out; one function per event |

### Who is signed in

```dart
// Before: an auth notifier, and a signOut that clears each provider and
// each cache it remembers to.

// After: everything about the user is made through one scope.
final token = secret('token');
final session = scope('session', token.call);
void signOut() => token.clear();

final repos = session.paged(fetchRepos, cache: 'repos', shape: repoShape);
```

Signing out forgets all of it, and nothing is fetched while signed out.
Move every per-user provider into the scope; search the old `signOut`
for what it cleared, to be sure none is missed.

### A write the user makes

```dart
// Before: an optimistic update, a try and catch that undoes it, and, if
// the app works offline, an outbox of its own.

// After
final _setDone = session.queued('setDone', api.setDone, shape: doneShape,
  about: (change) => change.id,
  onRejected: (change, error) => todos.reload());

void setDone(Todo todo, bool done) {
  todos.mutate((all) => [for (final t in all) t.id == todo.id ? t.withDone(done) : t]);
  _setDone(DoneChange(todo.id, done));
}
```

### Routes

| Before | After |
|---|---|
| `GoRoute(path: '/', builder: ...)` | `final home = screen('/', homeView);` |
| a path with parameters | `screenOf<T>('/repos/:id', view, fromPath:, toPath:)` |
| `redirect:` to sign-in | `requires: signedIn`, with `guard(() => session.isOpen, orElse: signInScreen)` |
| `context.go('/repos/7')` | `onTap: repoScreen.go(7)` |
| a shell with a bottom bar | `tabs('/', [tab(inbox, ...), tab(profile, ...)])` |

A guard shows the sign-in screen in place and reveals the screen that
was asked for afterwards, so the "where was the user going" parameter of
a redirect is not needed.

### A screen

| Before | After |
|---|---|
| `ConsumerWidget`, `ConsumerStatefulWidget` | a named function: `Widget homeView() => Page(...)` |
| `Scaffold` + `AppBar` | `Page(title:, actions:, [...])` |
| `.when(loading:, error:, data:)` | `thing.view((value) => ...)` |
| `ListView.builder` + scroll listener + `RefreshIndicator` + footer | `things.list(row)` |
| `TextEditingController` + `TextField` | `Input(field, label:)` |
| `Form` + validators | `form([...], submit:)` and `field('', [rules])` |
| `setState` for local state | `keep('name', () => state(...))` |
| `showDialog`, `showModalBottomSheet` | `confirm`, `alert`, `sheet` |
| `Theme.of(context)` | `tokens`, and `Styles` for looks |

Every screen gets examples, one per state a user can see, and is added
to the list the check runs. Texts move to `texts.dart`.

## What does not move

* **Widgets Featherline lacks.** The survey names them: a slider, a
  stepper, a data table, a drawer, a snack bar, tabs inside a page among
  others. Keep such a screen in Material, reading the new logic through
  `Watch`, or use raw Flutter widgets inside a Featherline screen.
* **The look.** Featherline does not draw Material. A moved screen looks
  different, and someone must look at each one.
* **A database of your own, push notifications, maps, cameras.** They
  stay as they are.

## For an agent

One feature per run. Report, for each: the behaviour tests written
against the old code and their result, the same tests against the new
code, the check's line, the lines of code before and after, the packages
that could now be removed, and anything left in Material and why. Do not
change what a test asserts to make it pass; if behaviour had to change,
say so.
