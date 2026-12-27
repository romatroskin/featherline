# Building with Featherline: a guide for agents

Read this before writing code in a Featherline app. It is short on purpose.
The full reference is `README.md` beside this file; an app may add its own
`AGENTS.md` with its conventions.

## The loop

1. Read the feature folder you are changing, and one neighbour as a pattern.
2. Write the logic, then its test. Run the logic test.
3. Write the screen and its examples.
4. Run the check and the tests. Fix every problem they report.
5. Report what you ran and what it printed. Never report a check you did
   not run.

```sh
flutter test                         # everything in this package
flutter test test/check_test.dart    # every example of every screen
dart run featherline_check:doctor    # what the Android and iOS files lack
flutter test test/pictures_test.dart # a picture of every example, in build/pictures
```

Look at the pictures of a screen you built or changed before you report
it done. The check proves a screen fits and can be used; only a picture
shows whether it looks right.

The check prints one line starting with `FEATHERLINE_CHECK`, holding JSON:
`{"ok": true, "screens": 7, "cases": 160, "problems": []}`. Done means
`"ok": true` and all tests passing. Each problem names its `kind`,
`screen`, `example`, `size`, `theme` and `message`, so go straight to it.

| Kind | Meaning | Usual fix |
|---|---|---|
| `overflow` | content does not fit at some size, language or text size | let text wrap; use `Row`, `Column`, `Grid`; never fixed widths |
| `tap-target` | a control is smaller than 48 by 48 | use `Button`, `Tile`, `Pressable` |
| `label` | a control has no name for screen readers | give `label:` |
| `contrast` | text is too faint on its background | use token colours |
| `tokens` | the theme's own colours fail contrast | fix the theme |
| `no-examples` | a screen has no examples | add them |
| `hot-reload` | a screen body is written inline | make it a named function |
| `shape` | a shape cannot write and read back its sample | fix the shape |
| `step` | a walk-through step failed | fix the screen or the step |
| `exception` | something threw while showing the example | read the message |

When you add a `permission(...)`, a server, or notifications, run the
doctor: it prints the lines the Android and iOS files need. A missing one
fails silently on a device, or fails the build after minutes.

## Where code goes

```
lib/
  main.dart                    the home screen and the list of every screen
  texts.dart                   every text the user reads, per language
  <feature>/<feature>.dart          logic
  <feature>/<feature>_screens.dart  screens and their examples
test/
  logic_test.dart   app_test.dart   check_test.dart
```

* A logic file imports `package:featherline/core.dart` only. No widgets.
  Its tests run without drawing anything.
* A screens file imports `package:featherline/featherline.dart`.
* Do not import `package:flutter/material.dart` or `cupertino.dart`.

## Rules that are easy to break

1. **Screen bodies are named functions.** `final home = screen('/', homeView);`
   then `Widget homeView() => Page(...)`. An inline closure does not hot
   reload, and the check reports it.
2. **Every screen has examples**, one per state a user can see: loaded,
   empty, loading, failed, and any state special to it.
3. **Every new screen is added to the list of all screens** the check and
   the gallery use.
4. **No text in a screen.** Add it to `texts.dart` in every language.
5. **State is declared, not managed.** No `setState`, no controllers, no
   `BuildContext`, nothing to dispose.
6. **Pick the lifetime by where you declare it:**

   | Lives as long as | Write |
   |---|---|
   | the app | a top-level `final x = state(...)` |
   | the signed-in user | `session.state(...)`, `session.resource(...)`, `session.paged(...)`, `session.queued(...)` |
   | one visit of a screen, or one component | `keep('name', () => ...)` inside its body |

   Anything about the user goes through the scope. It is then fetched only
   while signed in and forgotten on sign-out, with no code from you.
7. **Server calls go through the app's `api`**, never a raw HTTP client.
   Types cross the wire through a `shape`, never hand-written JSON code.
8. **A write the user makes is `queued`**, so it works offline: change what
   is shown with `mutate`, then call the queued write.
9. **A new server route gets an answer in the stand-in** (`stub`), in the
   server's own format, or examples and tests cannot reach it.
10. **Colours, spacing and type come from tokens.** No literal colours or
    pixel paddings in screens.

## Recipes

### A value and what follows from it

```dart
final query = state('');
final shown = computed(() => all().where((t) => t.title.contains(query())).toList());
```

### Data from the server

```dart
// models: one shape per type, in the server's format
class const Repo(final int id, final String name, final int stars);
final repoShape = shape<Repo>(Repo.new, {
  'id': (r) => r.id, 'name': (r) => r.name, 'stargazers_count': (r) => r.stars,
});

// client
Future<Chunk<Repo>> fetchRepos(String? cursor) => server.page('/user/repos', cursor, shape: repoShape);

// logic: fetched while signed in, kept for offline
final repos = session.paged<Repo, String>(fetchRepos, cache: 'repos', shape: repoShape);

// screen
Widget reposView() => Page(title: texts().repositories, [
  repos.list(repoRow, empty: texts().noRepositories),
]);
```

`resource(fn, cache:, shape:)` is the same for one value; show it with
`thing.view((value) => ...)`. Both show loading, failure with a retry, and
their content, without code from you.

### A write that works offline

```dart
// What is sent must say everything the server needs. Here: which todo, and
// whether it is done. A type of your own passes its shape.
class const DoneChange(final int id, final bool done);
final doneChangeShape = shape<DoneChange>(DoneChange.new, {'id': (c) => c.id, 'done': (c) => c.done});

final _setDone = session.queued<DoneChange>('setDone', api.setDone, shape: doneChangeShape);

void setDone(Todo todo, bool done) {
  todos.mutate((all) => [for (final t in all) t.id == todo.id ? t.withDone(done) : t]);  // shown now
  _setDone(DoneChange(todo.id, done));                                                    // sent now or later
}
```

* The argument is saved until it is sent. Text, numbers and booleans need
  nothing more; any other type passes its `shape:`.
* The name (`'setDone'`) must be unique in the app and must not change.
* Declare it at the top level of a logic file, not inside a screen, so a
  write left waiting by an earlier run is sent whichever screen is open.
* When only the latest matters (a toggle, a setting), pass
  `about: (value) => ...` naming what the write is about; a newer one then
  replaces one still waiting.
* Writes go out in the order they were made. One may be sent twice if its
  answer was lost, so it must be harmless to repeat.
* While writes are waiting, a cached resource or list keeps what the user
  sees. When the last one is sent, cached resources and lists load again.
* If the server refuses a write for good (400, 403, 404, 409, 410, 422) it
  is not retried: it moves to `outbox.failed`, and what you showed ahead of
  the answer is now wrong. Pass `onRejected: (value, error) => ...` to put
  it right, usually by reloading what the write touched.

### A question the server answers with yes or no

Some servers answer a question by status alone: 204 for yes, 404 for no.
A GET that fails throws `ServerError` carrying the status:

```dart
Future<bool> fetchStarred(RepoRef repo) async {
  try {
    await server.send('GET', '/user/starred/${repo.path}');
    return true;
  } on ServerError catch (error) {
    if (error.status == 404) return false;
    rethrow;
  }
}
```

### A screen with an argument, its examples and a walk-through

```dart
final repoScreen = screenOf<RepoRef>('/repos/:owner/:repo', repoView,
  requires: signedIn,
  fromPath: (p) => RepoRef(p['owner']!, p['repo']!),
  toPath: (r) => {'owner': r.owner, 'repo': r.name},
  examples: [
    example('open issues', signedInOnSamples(), sampleRepo),
    example('show closed', signedInOnSamples(), sampleRepo).then([
      .tap('Closed'),
      .see('Text in a row overflows'),
    ]),
  ]);

Widget repoView(RepoRef repo) => Page(title: repo.name, [...]);
```

Open it with `onTap: repoScreen.go(ref)` or `repoScreen.open(ref)`.
Steps: `.tap(text)`, `.enter(label, text)`, `.see(text)`, `.gone(text)`.
`tap` needs the control's whole text, or the spoken name of a control
without text (`.tap('Back')`); `see` and `gone` match part of a
text, with capitals as written. Steps are written in the app's first
language and run in that language only.

State a screen makes for itself with `keep` does not exist until the
screen opens. An example reaches it by its name:
`kept<RepoStar>('star', (star) => [star.starred.pending()])`.

### State for one visit of a screen

```dart
Widget issueView(IssueRef ref) {
  final thread = keep('thread', () => IssueThread(ref));   // let go when the screen closes
  ...
}
```

### Your own component

```dart
class Pill extends Component {
  const Pill(this.text, {super.key});
  final String text;
  @override
  Widget build() => Box(style: const Style(fill: .surface, radius: 999, padX: .md), [Text(text, kind: .caption)]);
}
```

Something tappable is built on `Pressable(label:, onTap:, builder:)`.

### Texts

```dart
class const Texts({required final String star, required final String starred});
Texts texts() => byLanguage({'en': const Texts(star: 'Star', starred: 'Starred'),
                             'es': const Texts(star: 'Destacar', starred: 'Destacado')});
```

### The stand-in server and a logic test

```dart
final sample = stub({
  'PUT /todos/:id/done': (call) => const Reply(204),
});

test('ticking a todo shows at once and is sent', () async {
  await signIn();
  setDone(todos.data!.first, true);
  expect(todos.data!.first.done, true);
  await settle();
  expect(sample.calls, contains('PUT /todos/1/done'));
});

test('a tick made offline waits and is sent later', () async {
  await signIn();
  sample.reachable = false;
  setDone(todos.data!.first, true);
  await settle();                 // let the failed try finish first
  sample.reachable = true;
  await outbox.flush();
  expect(sample.calls, contains('PUT /todos/1/done'));
});
```

`sample.reachable = false` acts as a lost connection. `outbox.flush()`
does nothing while an earlier try is still running, so settle before it.
If the stand-in should agree with what was written to it (a count, a
flag), make it remember, and clear that between tests.

## Components at a glance

`Page(title:, [...])`, `Column`, `Row`, `Grid`, `Box`, `Text(kind:)`,
`Markdown`, `Input(field, label:)`, `Button(text, onTap:)`,
`Check`, `Switch`, `Choose`, `Select`, `DateInput`, `TimeInput`, `Pager`, `Tile(title, subtitle:, leading:, trailing:, onTap:)`,
`ListOf`, `Message`, `Spinner`, `Icon`, `Image(source, label:)`,
`confirm`, `alert`, `sheet`. A disabled control is `onTap: null`.

## When the framework lacks something

Do not reach around it with raw Flutter or a new package silently. Use
what exists, and say in your report what was missing. Raw Flutter is
available as `import 'package:flutter/widgets.dart' as fl;` when a screen
truly needs it.

## Your report

State: the files you added or changed, the commands you ran, the
`FEATHERLINE_CHECK` line and the test totals exactly as printed, and
anything you could not verify.
