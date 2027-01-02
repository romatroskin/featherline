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

## Checking a component of your own

A component you build can be checked by itself, with no screen around it:

```dart
// test/components_test.dart
import 'package:featherline_check/featherline_check.dart';

void main() {
  checkComponents({
    'Chip': () => Chip('Honey', onTap: () {}),
    'Chip, chosen': () => Chip('Honey', chosen: true, onTap: () {}),
    'Chip, switched off': () => const Chip('Honey', onTap: null),
  });
}
```

Each entry is one way the component can look. Every one is put through:

* **each state a person can put it in**: at rest, focused from the
  keyboard, under the pointer, and held down;
* **two widths**, 320 and 600, and **two text sizes**, normal and one and
  a half times (`widths:` and `textScales:` change them);
* **light and dark**.

It reports the same problems as the screen check (`exception`, `overflow`,
`tap-target`, `label`, `contrast`), each with the `component`, `width`,
`textScale`, `theme` and `state` it was found in, on one
`FEATHERLINE_CHECK` line:

```json
{"ok":false,"components":3,"cases":24,"problems":[
  {"kind":"contrast","component":"Chip","width":320.0,"textScale":1.0,
   "theme":"dark","state":"hovered","message":"..."}]}
```

Holding a component down does not count as a tap, so nothing it does is
set off, and whatever it changes is undone. To assert on one case yourself,
`componentProblems(tester, () => Chip('Honey', onTap: () {}))` returns the
list.

## Quill: the app while it runs

Everything above reads the code or draws screens in a test. Quill
connects to the app while it runs on a simulator, an emulator or a
phone, and tells an agent (or you) what is in it. It can also press,
type, set a value, open a screen and save a picture, so an agent can try
what it built without a person looking.

```sh
flutter run --vmservice-out-file=.dart_tool/quill_uri --pid-file=.dart_tool/flutter.pid

dart run featherline_check:quill state                       # every named state and resource, with its value
dart run featherline_check:quill calls                       # the last 50 server calls
dart run featherline_check:quill see                         # what is on screen, in reading order
dart run featherline_check:quill picture                     # a PNG of the screen, in build/quill
dart run featherline_check:quill tap "Save" + state + calls  # several at once
dart run featherline_check:quill set period Period.month     # set a state to a Dart value
dart run featherline_check:quill tab                         # the same in a browser, live; also a tab in Flutter DevTools
```

Also `where`, `enter`, `go`, `back`, `reload` and `run`; without
arguments it lists them all. Each answer ends with a line that starts
with `FEATHERLINE_QUILL` and holds it as JSON, with `"ok": false` and a
`problem` when it could not be done.

Secrets are never printed: what is kept with `secret(...)` shows only as
set or not set. Nothing is added to the app's code, and it works with
debug builds only. The whole of it is in
[the manual](https://featherline.puffpuff.dev/check/quill/).

## Preen: a theme from one colour

[Preen](https://featherline.puffpuff.dev/preen/) is a page: pick a brand
colour and it shows a whole light and dark theme on a sample screen,
checks every pair of colours text is written with, and writes the Dart:

```dart
final lightTheme = Tokens.from(const Color(0xFF7A3EF0));
final darkTheme = Tokens.from(const Color(0xFF7A3EF0), dark: true);
```

It is also the Theme tab of Quill's page (`quill tab`, or the tab in
Flutter DevTools), where a switch shows the theme on the running app as
you change it.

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
pictures of each example; `CheckSize.book`, `.tabletop` and `.twoScreens`
are screens that fold. A picture shows an example as it starts,
before the steps of its walk-through; to picture a later state, give the
example that state with its overrides.

The pictures are drawn by the test engine: the type is Roboto from the
Flutter SDK unless the tokens name a family, pictures from the web are
missing, and there is no status bar, and a character Roboto does not
have, such as a symbol, an emoji or Chinese, is drawn as a box. Layout, colours and wrapping are as
on a device.
