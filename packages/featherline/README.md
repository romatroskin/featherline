# Featherline

A small, declarative layer on top of Flutter's `widgets` library. The goal is
that a person or an AI agent can build a whole app with little code, one way
to do each thing, and a tool that says what is wrong.

Status: **0.3.0, not yet published.** By the PuffPuff studio. See "What is verified" before relying on it.

## The whole API

Three primitives:

| Primitive | What it is | Example |
|---|---|---|
| `state(v)` | A value the UI reacts to | `final query = state('');` |
| `resource(fn)` | Async data with loading, error, retry, refresh. `paged(fn)` is the same for lists that load page by page. | `final todos = resource(fetchTodos);` |
| `screen(path, build)` | A destination with a path and examples | `final home = screen('/', homeView);` |

Supporting functions: `computed`, `effect`, `batch`, `untracked`,
`keep` (state for one screen or component), `shape` (JSON for your types), `stored` (state that survives restarts), `secret` (the same, encrypted),
`permission` (what the user has allowed), `queued` (writes that wait for
a connection), `notify` (local notifications),
`screenOf<A>` (a screen with one argument), `tabs`, `confirm`, `alert`,
`sheet`, `guard`, `example`, `back`, `scope` (the signed-in user),
`resetAll`, `api` and `stub` (a server and its stand-in),
`byLanguage` and `setLocale` for languages, `formatDate`, `formatNumber` and
`formatMoney` for values, and for
forms `field`, `form` and the rules `required`, `minLength`, `maxLength`,
`validEmail`, `pattern`, `rule`.

Components: `Page`, `Column`, `Row`, `Text`, `Input`, `Button`, `Check`,
`Switch`, `Choose`, `Select`, `DateInput`, `TimeInput`, `Pager`, `Scroll`, `Tile`, `ListOf`, `Message`, `Spinner`, `Grid`,
`Adaptive`, `Box`, `Icon`, `Image`. Your own are made with `Component`,
`Pressable`, `Box` and `Style`. Also `Watch` for a narrow
rebuild and `App` as the root.

### State

```dart
final count = state(0);
count();                      // read (and subscribe)
count.set(1);                 // write
count.update((n) => n + 1);
final doubled = computed(() => count() * 2);
```

No classes, no `setState`, no `BuildContext`, nothing to dispose. Anything
that reads a value updates when it changes.

### Resources

```dart
final todos = resource(() => api.list('/todos'), retries: 1);
todos();            // Loading, Ready or Failed
todos.data;         // the value, or null
todos.reload();     // refresh; the old value stays on screen
todos.mutate((all) => [...all, added]);   // local change
```

State read by the fetch function before its first `await` is a dependency:
when it changes the resource fetches again, and a late answer to the older
request is ignored.

On screen: `todos.view((items) => ...)` shows a spinner, an error with a
retry button, or your content.

### Lists that load page by page

```dart
final feed = paged((int? page) async {
  final result = await api.posts(page: page ?? 1);
  return Chunk(result.items, next: result.isLast ? null : (page ?? 1) + 1);
});

Page(title: 'Feed', [feed.list((post) => Tile(post.title))]);
```

The function gets the cursor of the page to load (null for the first) and
returns the items with the cursor of the next page. The cursor can be a page
number, a token or anything else. `feed.list` loads the next page as the end
scrolls into view, refreshes on pull-down, and shows loading and error
states for the first page and for further pages.

### Lists in sections

```dart
ListOf(contacts, contactRow, section: (c) => c.name[0])
threads.list(threadRow, section: (t) => dayOf(t.updatedAt))
```

`section` names the section of each item. Items next to each other with
the same name sit under one heading, which stays at the top of the list
while its section scrolls past and is pushed away by the next. Sort the
items by section first. `sectionHeader: (name) => ...` draws the heading
your own way.

### Different content in one scroll

```dart
Page(title: 'Home', [
  Scroll([
    Pager(offers, offerView, label: 'Offers', height: 160),
    Text('Recent', kind: .heading),
    orders.list(orderRow),
  ]),
])
```

Everything in a `Scroll` moves together. A list inside it still builds its
rows only as they come into view, keeps its sections, and loads its next
page near the end. `onRefresh` runs when the whole scroll is pulled down.
Scrolling to an item (`reveal`, `show`, `showEnd`) works for a list inside
it as it does for one on its own.

### Scrolling a list to an item

```dart
final jump = reveal<Comment>();

ListOf(comments, commentRow, reveal: jump)

jump(comment);   // scroll to that comment
jump.end();      // scroll to the last item
```

It works for rows that are far away and not built yet, whatever their
heights. A list that loads page by page has it built in:
`comments.show(comment)` and `comments.showEnd()`, called from the logic
after adding what the user wrote.

### Forms

```dart
final title = field('', [required(), maxLength(80)]);
final newTodo = form([title], submit: () async {
  await api.create(title());
});

Input(title, label: 'Title');            // shows the error under the field
Button('Save', onTap: newTodo.action);   // disabled while submitting
```

A field is state with rules. Its error shows once the user has changed the
field and left it, or tried to submit. `submit` runs only when every field
is valid, cannot run twice at once, and records what it throws in
`submitError`.

### Screens and navigation

```dart
final todoList = screen('/', todoListView);
final todoDetail = screenOf<int>('/todos/:id', todoDetailView);

Widget todoListView() => Page(title: 'Todos', [...]);
Widget todoDetailView(int id) => Page(title: 'Todo', [...]);

Tile(todo.title, onTap: todoDetail.go(todo.id));   // typed
Button('Back', onTap: back);
```

The path is the deep link. `String`, `int`, `double` and `bool` arguments
need nothing more.

### Tabs

```dart
final home = tabs('/', [
  tab(inbox, label: () => texts().inbox),
  tab(search, label: () => texts().search),
  tab(settings, label: () => texts().settings),
]);

runApp(App(home: home, screens: [inbox, search, settings, message]));
```

Each tab is an ordinary screen. The bar runs along the bottom on a phone
and down the side on a wide screen. A tab keeps its place and its state
while another is showing, and is built the first time it is visited.
`settings.go()` from anywhere switches to that tab, and a link or a tapped
notification that points at a tab's path does the same. A screen opened
from inside a tab covers the tabs.

### Dialogs and sheets

```dart
if (await confirm('Delete this expense?', action: 'Delete', danger: true)) {
  remove(expense);
}

await alert('Saved');

final Sort? picked = await sheet<Sort>(sortOptions);

Widget sortOptions() => Column([
  Text(texts().sortBy, kind: .heading),
  for (final sort in Sort.values) Tile(sort.label, onTap: () => close(sort)),
]);
```

`confirm` answers true or false; tapping outside or going back answers
false. A `sheet` slides up from the bottom on a phone and sits in the
middle on a wide screen; its content is tracked like a screen body, `keep`
inside it lasts until it closes, and `close(result)` hands the result back.

### How long state lives

| Lifetime | Declared as | Ends when |
|---|---|---|
| The app | a top-level `final`: `state`, `stored`, `resource` | the app closes |
| A signed-in user | through a scope: `session.state`, `session.resource` | they sign out or another user signs in |
| A screen or sheet | `keep('name', ...)` in its body | it closes |
| A component | `keep('name', ...)` in its `build` | it leaves the screen |

### The signed-in user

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

### Hot reload

Write a screen's body as a named function and pass it to `screen`, as
above. Hot reload replaces the code of named functions and methods. It
cannot reach a function written inline inside a `final`, because that
function was created once when the app started and keeps running its old
code until a restart. So this reloads:

```dart
final home = screen('/', homeView);
Widget homeView() => Page(title: 'Home', [...]);
```

and this needs a restart after every edit:

```dart
final home = screen('/', () => Page(title: 'Home', [...]));
```

The check tool reports an inline body as a `hot-reload` problem. Texts
follow the same rule, which is why they are a function
(`Texts texts() => byLanguage({...})`) and not a `final`.

Other things kept in a `final`, such as `state`, `computed`, `resource`
and a screen's list of examples, are created once and need a restart when
their declaration changes. That is how Dart treats every top-level value.

### Guards

```dart
final user = state<User?>(null);
final signedIn = guard(() => user() != null, orElse: signIn);

final account = screen('/account', accountView, requires: signedIn);
```

A guarded screen shows `orElse` in its place until the condition holds, then
shows itself. There is no redirect to manage: signing in reveals the screen
the user asked for, signing out hides every guarded screen at once, and
links to a guarded screen behave the same way.

### Examples and the check tool

```dart
final todoList = screen('/', todoListView, examples: [
  example('empty', [todos.withData([])]),
  example('loading', [todos.pending()]),
  example('failed', [todos.failing('No connection')]),
]);
```

The check tool is a separate package, `featherline_check`, added as a dev
dependency so apps do not ship a test library. In `test/check_test.dart`:

```dart
import 'package:featherline_check/featherline_check.dart';

void main() => checkScreens([todoList, todoDetail]);
```

An example can also walk through the screen. The check tool performs each
step and re-checks everything after it:

```dart
example('save empty').then([
  .tap('Save'),
  .see('Give the todo a title'),
  .enter('Title', 'Water the plants'),
  .gone('Give the todo a title'),
])
```

`tap` finds a control by its text, or a checkbox by its label. `enter` finds
an input by its label. Navigation works inside a walk-through. Whatever a
case changes is undone before the next one runs.

`flutter test` then renders every example at phone and tablet size in light
and dark, and prints one line starting with `FEATHERLINE_CHECK` holding JSON (also
written to `build/featherline_check.json`):

```json
{"ok": false, "screens": 2, "cases": 28, "problems": [
  {"kind": "overflow", "screen": "/", "example": "loaded",
   "size": "phone", "theme": "light", "message": "..."}
]}
```

Problem kinds: `exception`, `overflow`, `tap-target`, `label`, `contrast`,
`tokens`, `no-examples`, `step`. A problem found during a walk-through also
carries a `step` field such as `2: see "Give the todo a title"`.

State a screen makes for itself with `keep` does not exist until the
screen opens, so an example names it and says what to override once it has
been made:

```dart
example('still finding out', [
  kept<RepoStar>('star', (star) => [star.starred.pending()]),
])
```

### Theming

Components read `Tokens` (colours, spacing unit, radius, font) and nothing
else. `App(light: ..., dark: ...)` switches with the system setting.

### Inputs

```dart
Input(email, label: 'Email', kind: .email)
Input(password, label: 'Password', kind: .password)
Input(notes, label: 'Notes', lines: 4)

Switch(wifi(), label: 'Wi-Fi', onChanged: wifi.set)

Choose(sort, label: 'Sort by', options: {
  Sort.newest: 'Newest first',
  Sort.oldest: 'Oldest first',
})
```

`kind` picks the keyboard and hides a password. `lines` makes a field
several lines tall. `Switch` is for a setting that takes effect at once.
`Choose` shows a few options with the chosen one marked, bound to state
like `Input`.

### Choosing from many, a date, or a time

```dart
final country = state('mx');
final due = state<DateTime?>(null);
final opens = state<Time?>(const Time(9, 0));

Select(country, label: 'Country', options: {'mx': 'Mexico', 'us': 'United States'})
DateInput(due, label: 'Due', hint: 'No date', first: DateTime.now(), clearable: true)
TimeInput(opens, label: 'Opens at', step: 15)
```

`Select` is a field that opens the list of options; use it when there are
too many for `Choose` to keep on screen. With more than eight it has a
field to narrow the list by typing.

`DateInput` opens a calendar. Its names and the day the week starts on
follow the language in effect, each day is announced in full to a screen
reader, and `first` and `last` limit what can be chosen.

`TimeInput` opens a choice of hour and minute, counted to 12 with AM and
PM or to 24 as the language does. It holds a `Time`: an hour and a minute
with no date. `opens.on(day)` puts it on a day, and `formatTimeOfDay`
writes it for people.

All three work with a form `field` and show its problem, and take
`style:` on top of the app's input style.

For a calendar of your own, the logic is in the core:
`calendarWeeks(month)`, `weekdayInitials()`, `firstDayOfWeek()`,
`formatMonth(month)` and `sameDay(a, b)`.

### Carousels and strips of cards

```dart
final shown = state(0);

Pager(photos, photoView, label: 'Photos', height: 240, page: shown)   // one at a time
Pager(photos, photoView, label: 'Photos', height: 240, peek: 0.15)    // the next one shows at the edge
Pager(cards, cardView, label: 'Offers', height: 120, width: 160)      // a strip that snaps card by card
```

The user swipes sideways and each item snaps into place. `page` follows
the item in view and moves the pager when set. Dots under it show the
place; with a mouse, arrows appear at the sides and work from the
keyboard. A screen reader hears the label and "2 / 5".

### Pictures and icons

```dart
Image('https://example.com/cover.jpg', label: 'Album cover', height: 180)
Icon(AppIcons.add, label: 'Add')
```

`Image` loads from the network when the source starts with `http`, and
from the app's assets otherwise. While loading or on failure it shows a
quiet placeholder of the same size. `label` must be given: a description,
or null for decoration.

Featherline ships no icon set. `Icon` draws icon data from any icon font in
the app's colours. With the `cupertino_icons` package an app names the
glyphs it uses:

```dart
const inbox = IconData(0xf871, fontFamily: 'CupertinoIcons', fontPackage: 'cupertino_icons');
```

### Markdown

```dart
Markdown(issue.body, onLink: openLink)
```

Shows text written in markdown in the app's own type and colours:
headings, bold, italic, strike-through, inline code, links, bare web
addresses, bulleted, numbered and task lists (nested), quotes, code blocks,
tables and images. Wide code and tables scroll sideways, so nothing
overflows on a narrow phone or with large text. A link is announced as a
link and calls `onLink` with its address; the app decides what opening
means (another screen, or the browser).

A line end inside a paragraph starts a new line, as in comments and chat.
Pass `lineBreaks: false` for a document whose lines are wrapped by hand.

For logic and one-line previews, without any UI:

```dart
plainText('**Fixed** in `api`')   // 'Fixed in api'
parseMarkdown(text)               // the blocks, to show some other way
```

### Styles: any look, in one value

A `Style` says how a box looks and how that changes with what is going on:

```dart
const pill = Style(
  fill: .primary,
  ink: .onPrimary,
  radius: 999,
  padX: .lg,
  shadow: 4,
  hovered: Style(shadow: 8),
  pressed: Style(shadow: 0, opacity: 0.9),
  disabled: Style(fill: .surface, ink: .muted),
);
```

It covers fill, a gradient, text colour, outline (all round or underneath),
corner radius, padding, shadow and opacity, each optionally different while
hovered, selected, focused, pressed, invalid or disabled. Changes between
looks are animated. Colours are the app's own (`.primary`, `.surface`,
`.danger` and so on), which follow light and dark mode, or an exact one
with `Tint.color(...)`.

A style says only what it changes, so styles layer. A built-in component
has its own look; the app lays its look over that, once, in the tokens; and
one instance can differ again:

```dart
final brand = Tokens.light.copyWith(
  styles: const Styles(
    button: Style(radius: 999, uppercase: true),
    secondaryButton: Style(fill: .none, border: .border),
    input: Style(fill: .none, underline: true),
  ),
);

Button('Delete', onTap: remove, style: const Style(fill: .danger));
```

The rows, checkboxes, switches and pages of an app are restyled the same
way:

```dart
Tokens.light.copyWith(styles: const Styles(
  tile: Style(fill: .surface, radius: 14, padX: .md, selected: Style(fill: .primary)),   // rows as cards
  check: Style(radius: 12, selected: Style(fill: .danger, border: .danger)),             // ticked look
  toggle: Style(selected: Style(fill: .text)),                                           // switch when on
  page: Style(fill: .surface, padX: .lg),                                                // background, side space
))
```

For a `Check` and a `Switch`, `selected` is the look when ticked or on,
and `ink` is the colour of the tick or the knob. One `Tile`, `Check` or
`Switch` takes `style:` too.

### Your own components

A component is a class with one method:

```dart
class Chip extends Component {
  const Chip(this.label, {super.key, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build() => Pressable(
    label: label,
    onTap: onTap,
    builder: (context, press) => Box(
      press: press,
      style: const Style(radius: 999, hovered: Style(fill: .primary, ink: .onPrimary)),
      [Text(label, kind: .caption)],
    ),
  );
}
```

* `Component` is a Flutter widget underneath. It rebuilds on its own,
  without its parent; it can be `const` and take a `key`; it shows under
  its own name in the inspector; and an edit to `build` appears on hot
  reload. `build` takes no context, and state it reads is tracked.
* `Pressable` gives a touch target of at least 48 by 48, the hand cursor,
  Enter and Space to activate, a dimmed look while pressed or disabled, and
  with `label:` an announcement as a button. It tells the builder what is
  going on (`press`).
* `Box` draws a `Style` and lays its children out in a column.
* `tokens` gives the design tokens while building: `tokens.size(.md)`,
  `tokens.primary`, `tokens.textStyle(.body)`.

A component built this way follows the theme and dark mode, and the check
tool judges it like a built-in one. A small piece with no state of its own
can also be a plain function that returns a widget.

### State that belongs to a screen or a component

A top-level `final` lives as long as the app. For state that should start
fresh each time a screen opens, or that each instance of a component should
have for itself, ask for it while building:

```dart
Widget searchView() {
  final query = keep('query', () => state(''));
  final results = keep('results', () => resource(() => api.search(query())));
  return Page(title: 'Search', [Input(query, label: 'Search'), results.view(...)]);
}
```

The first build makes it; later builds get the same object. When the screen
closes or the component leaves the tree it is let go, and an effect or
resource is disposed. Kept things are told apart by name, so they can be
asked for in any order, and they survive a hot reload.

### Languages

```dart
class Texts(final String title, final String Function(int n) left);

Texts texts() => byLanguage({
  'en': Texts('Todos', (n) => n == 1 ? '1 left' : '$n left'),
  'es': Texts('Tareas', (n) => n == 1 ? 'Queda 1' : 'Quedan $n'),
});

Page(title: texts().title, [Text(texts().left(3))]);
```

The texts are an ordinary class, so a language that misses one does not
compile, every use is checked, and plurals are plain functions. The app
follows the device's language; `setLocale('es')` overrides it and
`setLocale(null)` follows the device again. A language tag is matched
exactly first (`es-MX`), then by language (`es`), then the fallback.

Featherline's own texts (Back, Try again, the default rule messages) come
in English and Spanish. For others pass `App(strings: {'fr': ...})` and add
to `ruleTexts`. Right-to-left languages mirror the layout.

For a translated validation message, write the rule as a function:
`(v) => v.trim().isEmpty ? texts().nameIt : null`.

### Dates, numbers and money

```dart
formatDate(due)                 // Dec 25, 2026    ·  25 dic 2026
formatDate(due, style: .full)   // Friday, December 25, 2026
formatTime(due)                 // 2:05 PM         ·  14:05
formatNumber(1234567.5)         // 1,234,567.5     ·  1.234.567,5
formatMoney(1234.5, 'EUR')      // €1,234.50       ·  1.234,50 €
formatPercent(0.25)             // 25%
formatCompact(1234567)          // 1.23M
```

They follow the language in effect, including regional differences (Mexico
and Spain write numbers differently), and update when it changes. A
language without formatting data falls back to English.

### Wide screens

On a tablet or desktop a `Page` keeps its content to a readable width
(`Tokens.contentWidth`, 640 by default) and centres it. Pass
`fullWidth: true` for pages that need the room, such as tables.

`Grid` lays children out in as many equal columns as fit, and `Adaptive`
picks a layout by the width it is given:

```dart
Grid([for (final p in photos) Thumbnail(p)], minItemWidth: 160);

Adaptive(
  compact: () => Column([summary, details]),
  expanded: () => Row([Expanded(child: summary), Expanded(child: details)]),
);
```

`Adaptive` measures its own space, not the screen, so inside a normal page
it sees at most the content width. Use `fullWidth: true` on the page for a
layout that should spread out.

### A list beside its detail

```dart
final todoList = screen('/', todoListView, detail: todoDetail);

Widget todoListView() => Page(title: 'Todos', [
  ListOf(todos, (t) => Tile(
    t.title,
    onTap: todoDetail.go(t.id),
    selected: todoDetail.shown() == t.id,
  )),
]);
```

Naming the detail screen is all it takes. On a phone `todoDetail.go(id)`
opens the todo on top, with a Back button. From 720 wide, the same call
shows it beside the list, the list stays, and `back()` closes it.
`todoDetail.shown()` says which item is showing, to highlight its row.

### Motion

Loading, failed and loaded states cross-fade, a field's error slides open
and a checkbox fills, all over `Tokens.motion` (200 ms by default). Set it
to `Duration.zero` to turn them off. They are also off when the device asks
for reduced motion.

### Saved state

```dart
final theme = stored('theme', 'system');
theme.set('dark');   // saved; still 'dark' after the app restarts
```

`stored` is `state` that outlives the app. Text, numbers, booleans and null
work as they are; anything else says how to become JSON and back:

```dart
final recent = stored<List<String>>(
  'recent',
  const [],
  fromJson: (json) => (json as List).cast<String>(),
);
```

There is nothing to set up: `App` reads saved values before it shows the
first screen. Under `flutter test`, in examples and in Plume, saved state
stays in memory, and `App(store: MemoryStore({'theme': '"dark"'}))` starts
a test from chosen values. `clear()` forgets a value. If the device's
storage fails, the app keeps working in memory and `storeError()` says what
went wrong.

It is for small things such as settings and drafts. It is not encrypted, so
do not keep passwords or tokens in it.

### Shapes: JSON without writing it twice

Saved state, cached resources and queued writes need to turn your types
into JSON and back. `shape` describes a type once for both directions:

```dart
class const Todo(final int id, final String title, final bool done, [final String notes = '']);

final todoShape = shape<Todo>(Todo.new, {
  'id': (t) => t.id,
  'title': (t) => t.title,
  'done': (t) => t.done,
  'notes': (t) => t.notes,
});

final saved = stored('todos', <Todo>[], shape: todoShape.list);
final todos = resource(fetchTodos, cache: 'todos', shape: todoShape.list);
final addTodo = queued('addTodo', sendTodo, shape: todoShape);
```

List every constructor argument in the constructor's order. Text, numbers,
booleans and null need nothing more; any other field names its shape:

```dart
shape<Task>(Task.new, {
  'title': (t) => t.title,
  'due': (t) => t.due,
  'price': (t) => t.price,
  'tags': (t) => t.tags,
  'owner': (t) => t.owner,
  'priority': (t) => t.priority,
}, using: {
  'due': date,
  'price': decimal,
  'tags': listOf<String>(),
  'owner': userShape,
  'priority': oneOf(Priority.values),
});
```

`.list` and `.orNull` derive the shape of a list or of a nullable value,
and `mapOf` of a map. A field missing from older saved data is passed as
null, or left to its default when it is an optional argument at the end.

There is no code generation, so the match between the field list and the
constructor is found when the app runs, not when it compiles. Give the
check tool a sample and it catches a wrong order, a wrong type or a missing
required field before anything ships:

```dart
checkScreens(screens, shapes: [todoShape.sample(aTodo)]);
```

It cannot catch an optional field the shape forgets to list; that field is
simply not saved. `toJson:` and `fromJson:` written by hand still work
wherever `shape:` does. A constructor with named arguments needs a function in
its place: `shape<Repo>((int id, String owner) => Repo(id: id, owner: owner), {...})`.

### Secrets

```dart
final token = secret('token');

token.set(response.token);   // saved in the keychain
token();                     // null until something is saved
token.clear();               // sign out

final signedIn = guard(() => token() != null, orElse: signIn);
```

A secret is text kept in the device's protected storage: the keychain on iOS
and macOS, encrypted storage on Android. It is state, so a guard that reads
it lets the user in the moment they sign in and shows the sign-in screen the
moment the secret is cleared. Like saved state, it needs no setup and stays
in memory in tests, examples and Plume.

Two things the platforms do that are worth knowing: on iOS the keychain
outlives the app, so a secret can still be there after the app is deleted
and installed again; and a macOS app needs the Keychain Sharing capability
turned on in Xcode.

### Permissions

```dart
final camera = permission(.camera);

switch (camera()) {
  .granted || .limited => Scanner(),
  .blocked => Button('Open settings', onTap: camera.openSettings),
  _ => Button('Allow camera', onTap: camera.request),
}
```

A permission is state with five values: `unknown` for the first moments
after start, `granted`, `limited` (part of it, such as selected photos),
`denied` (the app may ask) and `blocked` (the system will not ask again;
only the settings can change it). `request()` shows the system's question
and `openSettings()` opens the app's settings page. When the user comes
back to the app, every permission is looked up again, so a change made in
the settings shows at once.

The kinds are `camera`, `microphone`, `photos`, `location`, `notifications`,
`contacts`, `calendar` and `bluetooth`.

In tests, examples and Plume nothing reaches the system. An example shows a
state with `camera.withValue(Access.blocked)`, and a test chooses the
user's answer with `App(permissions: MemoryPermissions(answers: {...}))`.

The platforms still need their own declarations, which Featherline cannot
write for you: a usage text in `ios/Runner/Info.plist` (for the camera,
`NSCameraUsageDescription`) and a `<uses-permission>` entry in the Android
manifest. `dart run featherline_check:doctor` says which are missing and
prints the lines.

On iOS, an app built with Swift packages (Flutter's default now) needs
nothing more: the usage text switches the permission on. Clear Xcode's
DerivedData once after adding one. An app still on CocoaPods also needs
the matching `PERMISSION_CAMERA=1` line in its `Podfile`, or iOS reports
the permission as blocked. The
[permission_handler setup notes](https://pub.dev/packages/permission_handler#setup)
list every key.

### Talking to a server

```dart
final github = api(
  'https://api.github.com',
  headers: () => {if (session.isOpen) 'Authorization': 'Bearer ${session.key}'},
  onUnauthorized: signOut,
);

Future<Account> me() => github.get('/user', shape: accountShape);

final repos = session.paged((cursor) => github.page('/user/repos', cursor, shape: repoShape));

await github.post('/repos/$repo/issues/$n/comments', body: {'body': text});
```

`api` declares a server. Answers are read as JSON and, with a shape, into
your types; `headers` is asked for every request, so it can carry the
current token. `get`, `post`, `put`, `patch` and `delete` cover the calls,
and `send` gives the raw answer when the status or headers matter.

Failures mean something to the rest of the framework:

| Thrown | When | What follows |
|---|---|---|
| `Offline` | no connection, or no answer in time | a resource shows its error with Try again; a queued write waits |
| `Unauthorized` | the server answers 401 | `onUnauthorized` runs, usually signing out |
| `Rejected` | the server refuses a write for good (400, 403, 404, 409, 410, 422) | a queued write is set aside in `outbox.failed`, not retried |
| `ServerError` | any other error, and any failed GET (also a 404) | carries the status and the server's message |

`page` fetches one page for `paged`. By default the next page is the
address in the server's `Link` header. For a server that says it in the
body:

```dart
api.page('/feed', cursor, shape: postShape,
  items: (body) => (body as Map)['data'],
  next: (reply) => (reply.body as Map)['next'],
  cursorParameter: 'after')
```

#### A stand-in server

```dart
final sample = stub({
  'GET /user': (call) => {'login': 'ana', 'name': 'Ana Torres'},
  'GET /repos/:owner/:repo/issues': (call) => issuesOf(call.path['repo']!, state: call.query('state')),
  'POST /repos/:owner/:repo/issues/:number/comments': (call) => Reply(201, call.body),
});

example('loaded', [github.answeredBy(sample.answer), token.withValue('sample')])
```

`stub` is a table of routes answered from memory, in the server's own
format. Put in place of the network with `answeredBy`, it lets examples,
the gallery, the check tool and tests run without a connection, and load
their data the same way the real app does. `sample.calls` lists what was
asked, and `sample.reachable = false` acts as a lost connection.

### Working offline

Two additions make a screen work without a connection.

**Reads.** Give a resource or a paged list a cache name and what it last
had is kept on the device. The next start shows it at once while fresh
data loads, and keeps showing it if loading fails. A paged list keeps the
items loaded so far, up to sixty.

```dart
final todos = resource(
  () => api.list('/todos'),
  cache: 'todos',
  toJson: (all) => [for (final t in all) t.toJson()],
  fromJson: (json) => [for (final t in json as List) Todo.fromJson(t)],
);
```

**Writes.** Declare a write with `queued` and call it like a function. It
is sent at once when that works. When it does not, it is kept, also across
restarts, and sent later in the order the writes were made: after a wait
that grows from two seconds to a minute, when the app starts, and when it
returns to the front.

```dart
final addTodo = queued(
  'addTodo',
  (Todo todo) => api.post('/todos', todo.toJson()),
  toJson: (todo) => todo.toJson(),
  fromJson: Todo.fromJson,
);

todos.mutate((all) => [...all, todo]);   // show it now
addTodo(todo);                           // send it now or when possible
```

While writes are waiting, a cached resource keeps what the user sees
instead of replacing it with a server answer that does not include those
writes yet. When the last one has been sent, cached resources load again.

`outbox` tells the user what is going on:

```dart
if (outbox.waiting > 0) Text('${outbox.waiting} changes waiting to sync'),
for (final f in outbox.failed)
  Tile(f.error, trailing: Button('Discard', onTap: () => outbox.discard(f))),
```

A write the server refuses must not be retried for ever. Throw `Rejected`
from the send function, or pass `rejectIf: (error) => ...`, and the write
moves to `outbox.failed`, where the app can `retry` or `discard` it. Any
other error counts as "no connection" and is retried.

A refused write was usually shown to the user before the server answered.
`onRejected` is called with it, so the app can put back what it showed:

```dart
final setDone = queued('setDone', api.setDone, shape: doneChangeShape,
  onRejected: (change, error) => todos.reload());
```

When only the latest of several writes matters, say what a write is
about, and a new one takes the place of one still waiting:

```dart
final setStar = queued('setStar', api.setStarred, shape: starChangeShape,
  about: (change) => change.repo);   // star, unstar, star offline: one request
```

Two limits. The server should accept the same write twice without harm,
because a write whose answer was lost is sent again. And a waiting write
goes out only after the code that declares it has run, so declare `queued`
writes in files the first screen uses.

### Notifications

```dart
await notify('Buy milk', at: tomorrowAt9, id: 'todo-1', open: '/todos/1');
await cancelNotice('todo-1');
```

`notify` shows a notification now, or at a time. `open` is the path of the
screen a tap opens, also when the tap starts the app. The first call asks
for permission. `scheduledNotices()` lists what is still to come.

To reach the device, add the `featherline_notifications` package and call
`await useDeviceNotifications()` in `main`. Without it, and in tests,
examples and Plume, notifications stay in memory, where a test can read
them and tap one:

```dart
final system = MemoryNotifier();
useNotifier(system);
...
system.tap('todo-1');   // as if the user tapped it
```

These are notifications the app schedules itself. Push is not part of this
version.

### Reaching raw Flutter

Featherline uses the names `Page`, `Column`, `Row` and `Text`. To use Flutter's own
widgets next to them:

```dart
import 'package:flutter/widgets.dart' as fl;
```

Any Flutter widget can be a child of a Featherline component and the reverse.

## Running the example

The example app is in [`examples/todo`](../../examples/todo):

```sh
cd examples/todo
flutter run
flutter test
```

Needs Flutter 3.47 or later (Dart 3.13: primary constructors and dot
shorthands are used).

## What is verified

See [STATUS.md](../../STATUS.md) for what has been run, on which Flutter
version, and what has not. [DESIGN.md](../../DESIGN.md) explains why the API
looks the way it does.

## Known gaps in this version

* `Markdown` does not select or copy text, highlight code by language,
  or read HTML tags, footnotes and `@name` or `#123` references.
* `Input` has no magnifier while dragging a handle or the caret.
* No push notifications or background work.
* `formatMoney` writes the currency symbol only, so US and Mexican dollars
  both show as `$`.
* Pull-to-refresh is a gesture only; there is no button for people who
  cannot perform it, except on an empty list.
* No range of dates, and no field for a date and a time together.
* A resource lives as long as the app. There is no per-key cache with
  eviction yet.
* Screens take zero or one argument.

## Licence

BSD 3-Clause. See [LICENSE](LICENSE).
