# featherline_check

The check tool for [Featherline](https://pub.dev/packages/featherline). It renders every example of
every screen at phone and tablet size, in light and dark, performs each
example's walk-through steps, and reports what is wrong as JSON.

Add it as a dev dependency, then in `test/check_test.dart`:

```dart
import 'package:featherline_check/featherline_check.dart';
import 'package:my_app/main.dart';

void main() => checkScreens([home, detail]);
```

Run `flutter test`. The report is printed on one line starting with
`FEATHERLINE_CHECK` and written to `build/featherline_check.json`:

```json
{"ok": false, "screens": 2, "cases": 28, "problems": [
  {"kind": "overflow", "screen": "/", "example": "loaded",
   "size": "phone", "theme": "light", "message": "..."}
]}
```

Problem kinds: `exception`, `overflow`, `tap-target`, `label`, `contrast`,
`tokens`, `no-examples`, `hot-reload`, `shape`, `step`. A problem found during a walk-through also
carries a `step` field such as `2: see "Give the todo a title"`.

Whatever a case changes, by typing, tapping or loading, is undone before the
next case runs.

## Several languages

```dart
void main() => checkScreens(allScreens, locales: ['en', 'es']);
```

Every case then runs in each language, which catches a translation that no
longer fits its button or line. Problems carry a `locale` field.
Walk-through steps name controls by their visible text, so they run in the
first language only.

## Licence

BSD 3-Clause. See [LICENSE](https://github.com/romatroskin/featherline/blob/main/packages/featherline_check/LICENSE).

## Quill: the app while it runs

Everything above reads the code or draws screens in a test. Quill
connects to the app while it runs on a simulator, an emulator or a
phone, and tells an agent (or you) what is in it: the value of every
state by name, the calls it made to servers, and what is on screen. It
can also press, type, set a value and open a screen, so an agent can try
what it built and see what happened without a person looking.

Start the app so Quill can find it, then ask from the app's folder:

```sh
flutter run --vmservice-out-file=.dart_tool/quill_uri

dart run featherline_check:quill state
```

```
FEATHERLINE_QUILL {"ok":true,"state":{"period":{"kind":"state","value":"week","in":"package:showroom_example/screens.dart"},"roasts":{"kind":"resource","status":"ready","data":[...]}},"notReadYet":[]}
```

| Command | What it answers |
|---|---|
| `state` | every state, computed value, resource, list, form and scope by name, with its value now: what the app declares at the top level of its files, and what the screens now open keep with `keep` |
| `state <name>` | one of them |
| `calls` | the last 50 calls to servers: method, address, status or error, how long each took |
| `see` | what is on screen in reading order: each heading, text, button, field and switch with its name, value and state |
| `where` | the path of the screen on top |
| `tap "<name>"` | presses a control by its name, then shows the screen |
| `enter "<name>" "<text>"` | types into a field |
| `go <path>`, `back` | opens a screen by its path; goes back |
| `set <name> <dart>` | sets a state: `set period Period.month`, `set count 5` |
| `reload <name>` | fetches a resource or list again |
| `run "<dart>"` | runs Dart in the app's main file and prints what it gives |

The answer is printed for a person, and then once more on a last line
that starts with `FEATHERLINE_QUILL`, as JSON. When something cannot be
done the line holds `"ok": false` and a `problem` that says why.

The value given to `set` is Dart, written as it would be in the file
that declares the state, so an enum, a record or a constructor all work,
and a value of the wrong type is refused with the compiler's own reason.

How it works: `flutter run` opens the Dart VM's service for a debug
build and writes its address to the file named above. Quill connects to
it, reads the names of the app's top-level values from the VM, and asks
the framework inside the app to describe each one. Nothing is added to
the app's code. `--uri <address>` gives the address by hand; it is the
one `flutter run` prints as "A Dart VM Service ... is available at".

State grouped in a class of your own is listed one level in, as
`filters.query`; state kept by a screen says which screen keeps it.

Starting the tool is the slow part, so give it several commands at once
with `+` between them, and each is answered in turn:

```sh
dart run featherline_check:quill tap "Save" + state + calls
```

What it does not do yet:

* State more than one level inside your own objects is not listed.
* State kept by a screen exists while that screen is open; once it
  closes there is nothing to list.
* It works with a debug build only, since a release build has no VM
  service, and the app needs Featherline 0.4.1 or later.

## Checking the platform files

```sh
dart run featherline_check:doctor
```

Run it from an app's folder before the first build for a device. It reads
the app's code and its Android and iOS files, and prints what the code
uses that the files do not declare, with the file and the exact lines to
add:

* the Android version to compile against, which otherwise fails the build
  after several minutes;
* the internet permission, which debug builds have and release builds lack;
* each `permission(...)` the code asks for: the Android manifest line, the
  iOS reason text, and, for an app still on CocoaPods, the switch in the
  Podfile;
* what the notifications package needs on each platform.

It changes nothing. The last line starts with `FEATHERLINE_DOCTOR` and
holds the same as JSON, and the exit code is 1 when something is missing.
The function behind it is `findPlatformProblems(folder)` in
`package:featherline_check/doctor.dart`, for a test of your own.

## Keeping the rules of the guide

```sh
dart run featherline_check:rules
```

Reads the app's code and reports, with file and line, where it breaks
the rules of the agent guide: text written in a screen, a screen without
examples or missing from `allScreens`, a body written inline, `setState`
and controllers, a raw HTTP client, JSON code written by hand, literal
colours and paddings, a logic file that imports widgets, a server route
the stand-in cannot answer. It ends with `FEATHERLINE_RULES {json}` and
exit code 1 when something is found.

It reads the text of the code, not its meaning, so it can be wrong.
Where a finding is wrong or the code is meant, write
`// featherline: allow <rule>` on that line or the one above. To hold an
app to the rules in its tests:

```dart
test('no rule of the guide is broken', () {
  expect(checkRules('.').map((f) => '$f').toList(), isEmpty);
});
```

## Sizing a move from another stack

```sh
dart run featherline_check:survey
```

Run it in an existing Flutter app. It prints which of its packages
Featherline replaces, how many providers, server calls and routes there
are to move, and which Material widgets have no Featherline component
yet. The counts come from the text of the code: a guide to the size of the
work, not a proof. See `MIGRATING.md` at the root of the repository.

## A map of the app

```sh
dart run featherline_check:map
```

Prints what an app is made of, so nobody has to open every file to find
out: each screen with its path, the function that builds it, its
examples and its guard; each piece of state with how long it lives (the
app, the signed-in user, one visit of a screen); each call to the
server; and how many routes the stand-in answers. It ends with
`FEATHERLINE_MAP {json}`. An agent asked to change an app it has not
seen reads this first.

## Pictures of every screen

```dart
// test/pictures_test.dart
import 'package:featherline_check/pictures.dart';
import 'package:my_app/main.dart';

void main() => pictureScreens(allScreens);
```

`flutter test test/pictures_test.dart` saves a picture of every example of
every screen to `build/pictures`, with an `index.html` that shows them
all. A reviewer, or an agent that has just built a screen, can then look
at it without a device. Pass `dark:`, `sizes:` or `locales:` for more
pictures of each example.

The pictures are drawn by the test engine: the type is Roboto from the
Flutter SDK unless the tokens name a family, pictures from the web are
missing, and there is no status bar, and a character Roboto does not
have, such as a symbol, an emoji or Chinese, is drawn as a box. Layout, colours and wrapping are as
on a device.
