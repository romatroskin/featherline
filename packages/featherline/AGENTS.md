# Building with Featherline: a guide for agents

Read this before writing code in a Featherline app. It is short on purpose.
The full manual is at `featherline.puffpuff.dev`; an app may add its own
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
dart run featherline_check:rules     # where the code breaks the rules below, with file and line
flutter test test/pictures_test.dart # a picture of every example, in build/pictures
dart run featherline_check:map       # in an app you have not seen: its screens, state and server calls
```

To try what you built in the running app, start it so that you can reach
it and reload it without a keyboard:

```sh
flutter run --vmservice-out-file=.dart_tool/quill_uri --pid-file=.dart_tool/flutter.pid   # add -d <id> with several devices
kill -USR1 $(cat .dart_tool/flutter.pid)   # hot reload after an edit; -USR2 restarts
```

Read the output of `flutter run` after each reload: if it did not
compile, the app still runs the old code. Then Quill tells you what is in
the app and lets you use it:

```sh
dart run featherline_check:quill state          # every named state and resource, with its value now
dart run featherline_check:quill calls          # the server calls it made, with status or error
dart run featherline_check:quill see            # what is on screen, in reading order
dart run featherline_check:quill picture        # a PNG of the screen in build/quill, to look at
dart run featherline_check:quill tap "Save"     # press, and get the screen back; also enter, go, back
dart run featherline_check:quill scroll to "Markdown"   # a row further down is not built until scrolled to; also scroll down
dart run featherline_check:quill look dark      # the app in dark or light, for this run, without touching the device
dart run featherline_check:quill set count 5    # set a state to a Dart value; also reload <name>
```

Each answer ends with a line starting with `FEATHERLINE_QUILL`, holding
JSON; `"ok": false` means it could not be done. Starting the tool is the
slow part: give several commands at once with `+` between them, as in
`quill enter "Search" "date" + state + calls`. `tap` and `enter` already
give the screen back. With a browser on that computer and no shell, ask
for `quill tab --uri <any address flutter run printed>` to be started and
open the address it prints: the page's `quill` has `see()`, `tap(name)`,
`enter(name, text)`, `scrollTo(name)`, `look('dark')` and `picture()`. The manual page is
`docs/check/quill.md`.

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

## The files every app has

```dart
// lib/main.dart
final List<Screen> allScreens = [homeScreen, signInScreen, detailScreen];

void main() => runApp(App(title: 'My app', home: homeScreen,
    screens: allScreens.skip(1).toList(), light: lightTheme, dark: darkTheme));
```

`App` takes the place of `MaterialApp`, the router and any provider
scope. `home` is a screen without an argument; `light:` and `dark:` are
optional `Tokens` (`Tokens.light.copyWith(primary: ...)`).

```dart
// test/check_test.dart
import 'package:featherline_check/featherline_check.dart';
void main() => checkScreens(allScreens,
    locales: appLocales,                          // omit for one language
    shapes: [todoShape.sample(sampleTodo)]);      // each shape, tried on a sample

// test/pictures_test.dart
import 'package:featherline_check/pictures.dart';
void main() => pictureScreens(allScreens);

// test/components_test.dart: a component of your own, by itself, in every
// state (rest, focused, hovered, pressed), width, text size and theme
void main() => checkComponents({
  'Chip': () => Chip('Honey', onTap: () {}),
  'Chip, switched off': () => const Chip('Honey', onTap: null),
});

// lib/states.dart: the same map, for a person to look at
void main() => runApp(PlumeStates(components));   // package:featherline_plume
```

```dart
// lib/samples.dart: what examples share
List<Override> signedInOnSamples([List<Override> more = const []]) => [
  server.answeredBy(sample.answer), // the stand-in answers instead of the server
  token.withValue('sample-token'),  // somebody is signed in
  ...more,
];
```

The stand-in server and the sample data live in `lib/`, not `test/`,
because screen examples use them too. Models, the client and the
stand-in go in a folder named after the service (`lib/github/`); who is
signed in goes in `lib/session/`.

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
Future<Chunk<Repo>> fetchRepos(String? cursor) => server.page('/user/repos?per_page=30', cursor, shape: repoShape);
// `page` follows the server's `Link: rel="next"` header by itself; the cursor is the next address.
// For another scheme pass `next:` and `cursorParameter:`. Time allowed per call: `api(base, timeout: ...)`.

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

### Signing in

```dart
// lib/session/session.dart
final token = secret('token');                 // kept in the keychain
final session = scope('session', token.call);  // open while there is a token
void signOut() => token.clear();

final tokenField = field<String>('', [(v) => v.trim().isEmpty ? texts().pasteYourToken : null]);

final signInForm = form([tokenField], submit: () async {
  await server.get<Object?>('/user', headers: {'Authorization': 'Bearer ${tokenField().trim()}'});
  token.set(tokenField().trim());              // kept only once the server accepted it
  tokenField.reset();
});

String? signInProblem() => switch (signInForm.submitError) {
  null => null,
  Unauthorized() => texts().tokenNotAccepted,
  Offline() => texts().noConnection,
  final Object other => '$other',
};
```

`headers:` on one call goes over the api's own. `signInForm.action` is
null while it is submitting, so `Button(texts().signIn, onTap:
signInForm.action)` disables itself. `Input(tokenField, label: ...,
onSubmit: signInForm.action)` sends the form from the keyboard too. Guard the other screens with
`requires: signedIn`, where `final signedIn = guard(() => session.isOpen,
orElse: signInScreen);`.

### What a list and a resource offer

| | |
|---|---|
| read in a screen | `repos.list(row, where: (r) => r.name.contains(filter()), empty: ...)`, `repo.view((value) => ...)` |
| read in logic or a test | `repos()` (tracked), `repos.peek()` (not), then `.data`, `.error`; `repos.hasMore` |
| act | `repos.reload()` (a refresh that fails keeps what is shown), `repos.loadMore()`, `repos.mutate(...)` |
| in an example | `withData(items, hasMore:)`, `pending()`, `failing()`, and for a list `loadingMore(items)`, `failingMore(items)` |

One `view` or `list` on a page. Each takes the space left, as a list
does; two share it, and the second starts halfway down. For a small extra
above the list, read the value in the page's children instead:
`if (todos().data case final all?) Progress(all.where((t) => t.done).length / all.length, label: texts().done),`.

Files: `server.upload(path, Upload.file(file.path), onProgress: sent.set)`
sends one from the disk as a form; `server.download(path, to: filePath,
onProgress: got.set)` saves an answer to the disk. Neither holds the file
in memory. A download that stopped goes on from where it stopped when it
is asked for again; `resume: false` starts it over. An upload goes on too
when the server takes a file in parts (tus):
`server.uploadInParts(path, file, from: kept(), onStart: kept.set)`.

Failures: a GET that fails throws `ServerError(status, ...)`, also on
404. A write the server refuses for good (400, 403, 404, 409, 410, 422)
throws `Rejected`. 401 is always `Unauthorized`, no connection is always
`Offline`. Shown as text, each gives a sentence a user can read.

Data that exists once per id is a resource per key: `final repoAt =
session.resources<String, Repo>((path) => api.fetchRepo(path));` and
`repoAt(path).view(...)` in the screen; it keeps the 20 used last.

A resource that should not outlive the screen: make it in a function in
the logic file, so a test can call it too, and `keep` it in the screen.

```dart
Resource<Repo> repoAt(String path) => session.resource(() => api.fetchRepo(path));   // logic
final repo = keep('repo', () => repoAt(path));                                       // screen
example('loaded', [kept<Resource<Repo>>('repo', (made) => [made.withData(sampleRepo)])], 'a/b')
```

The third argument of `example` is the value the screen is opened with.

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

Something tappable is built on `Pressable`, which gives the touch target,
the keyboard and the screen reader; `press` says what is going on:

```dart
class Chip extends Component {
  const Chip(this.label, {super.key, this.chosen = false, required this.onTap});
  final String label;
  final bool chosen;
  final VoidCallback? onTap;                       // null switches it off
  @override
  Widget build() => Pressable(
    label: label,
    selected: chosen,
    onTap: onTap,
    builder: (context, press) => Box(
      press: press,
      center: true,                                // or its words sit at the top of the 48 px target
      style: const Style(radius: 999, selected: Style(fill: .primary, ink: .onPrimary)),
      [Text(label, kind: .caption)],
    ),
  );
}
```

Every component of your own goes in the map that `checkComponents` reads
(see the files every app has), so it is judged in every state. Five more
built from `Pressable`, `Anchored`, `Animated` and `Draw` are in the
manual's cookbook (`docs/components/cookbook.md`).

### A design of your own

Everything a design asks for is said in `Style`, `Text` and three parts.
Do not reach for raw Flutter for any of these:

```dart
// Text styles the design names, each once. The four kinds are restyled in the theme with Tokens(texts:).
const TextLook display = TextLook(size: 44, weight: FontWeight.w800, spacing: -1, height: 1.05);
Text('Fly further', look: display, align: TextAlign.center)
Text.rich([Span('Fly '), Span('further', look: TextLook(ink: .primary))])     // words that differ in one line

// A colour the theme has no role for, with its light and dark value.
const Tint accent = Tint.pair(Color(0xFF7A3EF0), Color(0xFFC9B2FF));

// Exact measures, shape, glass, gradient, shadow, borders.
Style(pad: Edges(left: 12, top: 6, right: 12, bottom: 10), width: 280, maxWidth: 420, aspect: 16 / 9)
Style(corners: Corners.top(20), clip: true)
Style(fill: Tint.color(Color(0x40FFFFFF)), blur: 10)
Style(gradient: [.primary, .surface], gradientAngle: 180, gradientStops: [0, 1])
Style(shadow: 8, shadowTint: accent, shadowY: 6, border: .border, borderEdges: Edges(bottom: 1))
// (A list the user puts in order: ListOf(items, row, onMove: (from, to) { ... }); `to` is counted in the new order.)
// Several shadows, or one inside the box: each a Shade(blur, x:, y:, spread:, tint:, inner:).
Style(shadows: [Shade(2, y: 1), Shade(24, y: 12), Shade(4, y: 2, inner: true)])

// Movement with a state: said in the style, and it eases by itself.
Style(rotate: -8, pressed: Style(scale: 0.94), hovered: Style(moveY: -2))

// Things on top of each other: the first child gives the size.
Layers([
  Image('assets/heron.jpg', label: 'A kite over the sea', height: 220),
  Layer(at: .bottomLeft, inset: .md, child: Text('Heron', kind: .title)),
  Layer.fill(child: Box(const [], style: Style(gradient: [.none, Tint.color(Color(0xAA000000))]))),
])

// Movement no state stands for: comes in, pulses, shakes when `play` changes.
Motion(from: Pose(opacity: 0, moveY: 16), delay: Duration(milliseconds: 60 * i), child: card)
Motion(steps: [Pose.rest, Pose(scale: 1.08), Pose.rest], repeat: true, ease: .smooth, child: dot)

// Movement that follows the scroll, or a number, in place of time.
Motion(from: Pose(opacity: 0, moveY: 24), follow: Follow.entering(), child: card)      // as it comes into sight
Motion(steps: [Pose.rest, Pose(opacity: 0)], follow: Follow.scroll(over: 200), child: hero)
Motion(steps: [Pose.rest, Pose(moveX: 160, opacity: 0)], at: pulled / 160, child: card)  // inside a Pull's builder
```

`rotate`, `scale`, `moveX`, `moveY` and `Motion` change how a thing is
drawn, never the room it takes. Every part of a `Style` works the same on
`Box`, `Button`, `Tile`, `Check` and `Switch`.

### Texts

```dart
class const Texts({required final String star, required final String starred});
Texts texts() => byLanguage({'en': const Texts(star: 'Star', starred: 'Starred'),
                             'es': const Texts(star: 'Destacar', starred: 'Destacado')});
```

An app in one language has one entry. `final appLocales = ['en', 'es'];`
beside it is what the check is given as `locales:`.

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

What those tests rely on, at the top of the file:

```dart
import 'package:featherline/core.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> settle() async {                  // lets answers arrive
  for (var i = 0; i < 10; i++) { await Future<void>.delayed(Duration.zero); }
}

final shown = <Effect>[];
void show(void Function() read) => shown.add(effect(read));   // stands in for a screen

setUp(() async {
  server.use(sample.answer);                   // the stand-in answers
  await openStore(MemoryStore());              // an empty device
  await openSecretStore(MemoryStore());        // an empty keychain
  signOut();
  signInForm.reset();
  show(() => todos());                         // nothing loads unless something reads it
});
tearDown(() { for (final e in shown) { e.dispose(); } shown.clear(); });

Future<void> signIn() async {
  tokenField.set('sample-token');
  expect(await signInForm.submit(), true);
  await settle();
}
```

To test "it is still there at the next start": `todos.dispose()`, open
copies of the stores with `openStore` and `openSecretStore`, and read the
list again; it starts over from what was kept on the device.

In a stand-in route, `call.path['id']` is a part of the path,
`call.query('page')` a query parameter, `call.body` what was sent and
`call.request` the whole request (`.url`, `.headers`). Header names
arrive in lower case: `call.request.headers['authorization']`.
`sample.reset()` forgets the calls made so far; do it between tests.

On the device, `cache: 'repos'` is kept under the key `cache.repos`, and
a `MemoryStore` can be read directly: `device.read('cache.repos')`.
Dispose a resource a test made itself, or it is fetched again at every
later sign-in.

A stand-in answer can carry headers: `Reply(200, body, {'link': '...'})`.
`reachable` is for the whole stand-in. One route failing:
`sample.fail('GET /todos', const Reply(500))`, or without a reply to
fail as `Offline`; `sample.reset()` mends it. A server that turns down a
wrong token: `stub({...}, accepts: (request) =>
request.headers['authorization'] == 'Bearer sample-token')` answers 401
to everything else.

The app on screen, in `test/app_test.dart`, starts from `App(home: ...,
screens: ..., store: MemoryStore(), secrets: MemoryStore())` with the
stand-in in place, pumps a few frames after each step, finds an input
with `find.byType(EditableText)` and goes back by tapping
`find.byType(BackButton)`. `EditableText` and `Size` come from Flutter:
`import 'package:flutter/widgets.dart' show EditableText, Size;`. Left
out, `store:` and `secrets:` mean the real device, so `main` passes
neither.

`sample.reachable = false` acts as a lost connection. `outbox.flush()`
does nothing while an earlier try is still running, so settle before it.
If the stand-in should agree with what was written to it (a count, a
flag), make it remember, and clear that between tests.

### Push notifications

```dart
await usePush(FirebaseCarrier());                 // main, once; other carriers plug in the same way
final bool on = await push.enable();              // asks the user, registers the device
effect(() { final t = push.token(); if (t != null && session.isOpen) saveDevice(t); });
effect(() { final m = push.last(); if (m != null) toast(m.title ?? ''); });   // one that arrived while open
```

A push whose data has `open` opens that screen on a tap. In a test,
`final service = MemoryPush(); await usePush(service);` then
`service.deliver(...)` and `service.tap(...)` play the server and the user.

### A notification from the device itself

```dart
await useDeviceNotifications();                   // main, once; package:featherline_notifications
await notify('Buy milk', at: tomorrowAt9, id: 'todo-1', open: '/todos/1');   // a tap opens that screen
```

### Work while the app is not in front

```dart
await useBackground(tasks: inBackground);         // main, once; package:featherline_background
await background.every('dev.example.app.sync', const Duration(hours: 4));   // the system picks the moment

@pragma('vm:entry-point')                         // at the top of a file: started without main
void inBackground() => runBackground({'dev.example.app.sync': () => outbox.flush()});
```

`useBackground()` alone gives a call under way time to finish when the app
is left. On iOS each task's name also goes in `Info.plist` and
`AppDelegate.swift`, as the package's README shows: without them the app
stops when the task is asked for. Say so in your report; do not leave it
out. What a task saves shows in the open app at its next start.

### The same app as a website

`featherline_html` (a preview) writes the app's screens out as plain HTML
pages that a search engine reads, live in the browser. The screens do not
change. Two small files are added:

```dart
// tool/site.dart: writes the pages
import 'package:featherline_html/site.dart';

Future<void> main(List<String> arguments) async {
  final Site site = await renderSite(
    home,
    name: 'Kite shop',
    script: '/app.js',
    light: lightTheme,
    dark: darkTheme,
    info: const SiteInfo(url: 'https://kites.example', description: 'Kites for light wind.'),
  );
  // Write each entry: an address ending in a file's name is a file,
  // any other is <address>/index.html. See examples/kites/tool/site.dart.
}

// web/main.dart: the same screens, live in the browser
import 'package:featherline_html/live.dart';

void main() => runLive(<Object>[home, kiteScreen, about], apis: <Api>[shop]);
```

```sh
dart run featherline_html:site tool/site.dart build/site
dart run featherline_html:site --js web/main.dart build/site/app.js
```

Keep what the pages import free of `dart:io` and of Flutter plugins: a
screen file imports `package:featherline/featherline.dart` and the app's
own code. What has no page form is listed in the package's README.

## Components at a glance

`Page(title:, [...])`, `Column`, `Row`, `Grid`, `Panes(start:, end:, show:)` (two panes; either side of a fold), `Box`, `Layers([base, Layer(at:, child:)])`, `Text(kind:, look:, align:)`, `Text.rich([Span(...)])`,
`Markdown`, `Input(field, label:)`, `Button(text, onTap:)`,
`Check`, `Switch`, `Choose`, `Segments`, `Select`, `DateInput`, `TimeInput`, `Slider`, `Stepper`, `Pager`, `Tile(title, subtitle:, leading:, trailing:, onTap:)`,
`ListOf`, `DataTable`, `Message`, `Spinner`, `Icon`, `Image(source, label:)`,
`Tooltip(message, child:)`, `Menu(label, items: [MenuItem(label, onTap:)])`,
`Badge(text)`, `Badge.count(n, label:, child:)`, `Avatar(name, image:)`, `Callout(text, title:, tone: .danger, action:, onAction:, onDismiss:)` (tones: `.neutral`, `.primary`, `.success`, `.warning`, `.danger`),
`Swipe(end: [SwipeAction(label, onTap:)], child: Tile(...))`,
`Accordion(title, [...])`, `Unfold([...], open:)`, `Progress(0.4, label:)`, `Ring(0.4, label:, child:)`, `Skeleton(height:)`, `Skeleton.text(lines:)`,
`confirm`, `alert`, `sheet`, `drawer`, `toast`. A disabled control is `onTap: null`.
`Switch` and `Check` show no words of their own (`label:` is for screen readers): put each in a row, `Tile(text, trailing: Switch(...))`, `Tile(text, leading: Check(...))`.
A panel of your own that floats beside a control: `Anchored(open:, onClose:, panel:, child:)`.
A number that eases, for a component of your own that animates: `Animated(value:, builder: (t) => ...)`,
`Animated.loop(builder:)`; both already respect reduced motion.
A number that follows a finger, for a component that is dragged: `Pull(axis:, stops:, at:, builder: (px) => ...)`.
Movement of your own: `Motion(from: Pose(...), child:)`, `Motion(steps: [...], repeat: true, child:)`.
A drawing in the theme's colours: `Draw(width:, height:, label:, (canvas, size, paints) { canvas.drawOval(Offset.zero & size, paints.fill(.primary)); })`.

Arguments used most: `Page(title:, actions: [...], [children])`,
`Input(field, label:, hint:, kind: .password)`, `Button(text, onTap:,
kind: .secondary)`, `Text(text, kind: .caption, color: tokens.danger)`,
`BackButton()`. A screen with two path parts: `screenOf<RepoRef>(
'/repos/:owner/:name', view, fromPath: (p) => RepoRef(p['owner']!,
p['name']!), toPath: (r) => {'owner': r.owner, 'name': r.name})`. The
manual is at `featherline.puffpuff.dev` (in the repository: `docs/`, one
file per page), and every public name has a doc comment in the source.

## When the framework lacks something

Do not reach around it with raw Flutter or a new package silently. Use
what exists, and say in your report what was missing. Raw Flutter is
available as `import 'package:flutter/widgets.dart' as fl;` when a screen
truly needs it.

## Your report

State: the files you added or changed, the commands you ran, the
`FEATHERLINE_CHECK` line and the test totals exactly as printed, and
anything you could not verify.
