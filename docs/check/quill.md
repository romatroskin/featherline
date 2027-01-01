# Quill: the app while it runs

The check tool reads the code and draws screens in a test. Quill connects
to the app while it runs on a simulator, an emulator or a phone, and
tells an agent (or you) what is in it: the value of every state by name,
the calls it made to servers, and what is on screen. It can also press,
type, set a value, open a screen and save a picture, so an agent can try
what it built and see what happened without a person looking.

## Starting the app for it

```sh
flutter run --vmservice-out-file=.dart_tool/quill_uri --pid-file=.dart_tool/flutter.pid
```

`--vmservice-out-file` writes down where Quill can reach the app. With
several devices connected, add `-d <device id>` from `flutter devices`.

`--pid-file` lets code that cannot press a key reload the app after an
edit:

```sh
kill -USR1 $(cat .dart_tool/flutter.pid)    # hot reload
kill -USR2 $(cat .dart_tool/flutter.pid)    # hot restart
```

Quill talks to the app as it is running. If a reload did not compile, the
app still runs the code from before. Quill notices: when a file under
`lib` was changed after the app last loaded its code, every answer
carries a `warning` and the files under `changedSinceLoaded`. The reason
is in the output of `flutter run`, where a failed reload says what did
not compile.

## Asking

From the app's folder:

```sh
dart run featherline_check:quill state
```

```
FEATHERLINE_QUILL {"ok":true,"state":{"period":{"kind":"state","value":"week","in":"package:showroom_example/screens.dart"},"roasts":{"kind":"resource","status":"ready","data":[...]}}}
```

| Command | What it answers |
|---|---|
| `state` | every state, computed value, resource, list, form and scope by name, with its value now: what the app declares at the top level of its files, and what the screens now open keep with `keep` |
| `state <name>` | one of them |
| `calls` | the last 50 calls to servers: method, address, status, error, how long each took |
| `see` | what is on screen in reading order: each heading, text, button, field and switch with its name, value, hint and state |
| `picture [file]` | saves a picture of the app's screen as a PNG, by default `build/quill/screen.png`, and prints where it is. It is what the app drew, without the status bar or the keyboard, which the system draws |
| `where` | the path of the screen on top |
| `tap "<name>"` | presses a control by its name, then shows the screen |
| `enter "<name>" "<text>"` | types into a field, then shows the screen |
| `swipe "<name>" left`, `right`, `up`, `down` | moves a finger across the thing with that name, as a real one would: a row that is swiped away, a carousel. Anything with a name will do. Needs `featherline` 0.6.1 in the app |
| `hold "<name>"` | a long press on it |
| `drag "<name>" <dx> <dy>` | drags it by so many pixels, slowly; `drag-held` rests a finger on it first, as moving a row in a list that reorders needs |
| `carry "<name>" <dx> <dy>` then `let-go` | the same as `drag-held`, but the finger is not lifted: what is carried stays carried, so `picture` and `see` show it in the air. `let-go` lifts the finger (it lifts by itself after half a minute). Needs featherline 0.6.5 in the app |
| `raise "<name>"`, `lower "<name>"` | steps a stepper or a slider up or down, as a screen reader's swipe does, then shows the screen. Their own buttons are not named to a screen reader, so `tap` cannot reach them; `see` marks what can be stepped with `raise` and `lower`. Needs `featherline` 0.6.1 in the app |
| `scroll down`, `up`, `left`, `right` | moves the page that way, as a swipe would, then shows the screen. A list builds only the rows near the screen, so what is further down is not there to press until it is scrolled to. Needs `featherline` 0.5.6 in the app |
| `scroll to "<name>"` | scrolls down, then up, until something with that name is on screen |
| `look dark`, `light`, `system` | draws the app as on a phone set to dark or light, for this run only; the device's own setting is not touched |
| `go <path>`, `back` | opens a screen by its path; goes back |
| `set <name> <dart>` | sets a state: `set period Period.month`, `set count 5` |
| `reload <name>` | fetches a resource or list again |
| `run "<dart>"` | runs Dart in the app's main file and prints what it gives |

Each answer is printed for a person and then once more on a line that
starts with `FEATHERLINE_QUILL`, as JSON; `--json` prints only those
lines. When a command cannot be done (nothing on screen has that name, no
state is called that) the line holds `"ok": false` and a `problem` that
says why, and the exit code is 1.

Starting the tool is the slow part, so give it several commands at once
with `+` between them. Each is answered in turn, and a command that
fails stops the ones after it:

```sh
dart run featherline_check:quill tap "Save" + state + calls
```

## What the answers hold

State grouped in a class of your own is listed by its place in it, up to
three levels in: `filters.query`, `board.counts[open]`,
`board.tabs[0].query`. A private field is named without its underscore,
so state reached through a getter is found under the field that holds
it. State kept by a screen says which screen keeps it.

A value of a type of your own is written through its `shape` when it has
one, so its fields can be read. Without a shape it is written as its
`toString()`.

The value given to `set` is Dart, written as it would be in the file
that declares the state, so an enum, a record or a constructor all work,
and a value of the wrong type is refused with the compiler's own reason.

## What it does not print

Anything kept with `secret(...)` is shown only as set or not set. State
whose name says it is private (it contains `token`, `password`,
`passcode` or `secret`) has its text hidden too, which covers the field
a token is typed into. A password field on screen is listed with dots,
as a screen reader hears it.

This matters because an agent's log is kept: a token printed there has
left the device. `run` executes any Dart you give it, so it can still
read such a value on purpose; do not ask it to.

## On the device: the panel

The command needs a computer beside the app. On a phone in your hand,
hold two fingers on the screen of a debug build for a moment and Quill's
panel opens over the app:

* **Calls**: the calls to servers, newest first, with status, time taken
  and error. It follows along while it is open.
* **State**: what the open screens keep with `keep`, and what the app
  saved on the device, with their values. Secrets say only whether they
  are set.
* **Screens**: where the app is, and its screens; one that opens without
  a value can be opened from here.

`openQuill()` opens it from code, for a button of your own, and
`quill panel` opens it from the command. In a release build neither the
gesture nor `openQuill()` does anything.

State declared at the top level of a file is not in the panel: its name
exists in the code, not in the running app, and only the command, which
reads names through the Dart VM, can list it.

## In a browser, and in Flutter DevTools

For a person at a computer there is a page: a table of the app's state by
name that follows the app, with a box to set each value and a button to
fetch each resource again; the calls to servers; and the screen, as a
picture and as the list of what is on it, with a button to press each
control and a box to type into each field.

```sh
dart run featherline_check:quill tab
```

prints an address to open in any browser. It serves the page from your
computer only, and passes the page's connection on to the app, so leave
it running while you use the page; Ctrl+C stops it.

An app started with a plain `flutter run` works too: give the command
any address `flutter run` printed, the VM service's or the link to
Flutter DevTools.

```sh
dart run featherline_check:quill tab --uri "http://127.0.0.1:60704/EyhL…=/devtools/?uri=ws://127.0.0.1:60704/EyhL…=/ws"
```

### For an agent that has a browser but no shell

An agent that can open pages on the computer, and cannot run commands
there, asks for the address `quill tab` printed and opens it. The page
has the same commands as a script, on `quill`:

```js
await quill.see()                      // what is on screen, in reading order
await quill.tap('Show: Closed')        // press by name
await quill.enter('Search', 'melos')   // type into a field
await quill.scrollTo('Markdown')       // scroll until that name is on screen; also scroll('down')
await quill.look('dark')               // dark, light or system, for this run only
await quill.picture()                  // the screen, as a PNG in base64
```

Pressing by name does not depend on where a control is, which a click on
a picture of a simulator does.

The same page is a tab in Flutter DevTools. Open DevTools for the running
app, as your editor or the link `flutter run` prints does, and look for
the `featherline_check` tab; DevTools asks once whether to enable it.

Its fourth tab, Theme, is Preen: pick a brand colour, see the whole
theme, and with "Show it on the running app" the app wears it as you
change it. The app goes back to its own theme when the switch is turned
off or the app starts again. [Theming](../components/theming.md) has
more.

The page hides what the command hides: secrets say only whether they are
set, and a private-looking name hides its text.

## How it works

`flutter run` opens the Dart VM's service for a debug build and writes
its address to the file named above. Quill connects to it, reads the
names of the app's top-level values from the VM, and asks the framework
inside the app to describe each one. Nothing is added to the app's code.
`--uri <address>` gives the address by hand; it is the one `flutter run`
prints as "A Dart VM Service ... is available at".

## What it does not do yet

* State kept by a screen exists while that screen is open; once it
  closes there is nothing to list.
* The warning about older code compares the clock of the computer with
  the clock of the device. On a phone whose clock is off by more than a
  second or two it can be wrong either way.
* It works with a debug build only, since a release build has no VM
  service. The app needs Featherline 0.4.1 or later; 0.4.2 for hidden
  secrets, and 0.4.3 for the warning about older code, the picture and
  the panel.
