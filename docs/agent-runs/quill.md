# An agent tries its own work: search in a running app, with Quill

The earlier runs showed that an agent can write a feature from the guide.
This one asks the next question: can it also find out whether the feature
works, in the running app, with nobody looking at the screen? It was the
first use of Quill by anyone but its author.

## The set-up

* **The agent:** a fresh session on the owner's computer, with the
  repository and an iOS simulator.
* **What it was given:** the guide (`packages/featherline/AGENTS.md`) and a
  brief: add a search field to the repository screen of Triage that
  narrows the issues by title, working together with Open / Closed; prove
  five things in the running app with Quill's own output; write down
  everything that got in the way.
* **What it could not use:** other example apps and the framework's
  source, unless the guide and the manual failed it, which it had to say.
* **The app** ran on its sample data (`lib/main_sample.dart`), so no
  account and no real token were involved. The agent started the app,
  signed in through Quill, and reloaded by signal.

## What it did

| | |
|---|---|
| Time | 18 minutes 50 seconds |
| App code | 75 lines added in 3 files |
| Tests | 4 logic tests, 3 screen examples with walk-throughs |
| `flutter test` | 306 passing |
| The check | `{"ok":true,"screens":7,"cases":224,"problems":[]}` |
| Starts of Quill | 11, about a second each before its commands |
| Hand edits to its code before merging | none |
| A person looking at the screen | not needed |

The session took 18 minutes 50 seconds from start to end. All five points were shown with Quill's output: the
field on the screen, the list narrowed with the search text in the
screen's own state, search and Open / Closed applying together, the
message when nothing matches, and an empty field after leaving and coming
back.

It also added something the brief did not ask for, and said so: a "Search
older issues" button, because a filtered list with no rows does not load
its next page, so "No title contains that text" could be untrue in a
repository with more issues than one page.

## What it found

About Quill, in its order of weight:

1. **`state` printed the secret token in plain text.** With a real account
   that is a real token in an agent's log.
2. **A failed `tap` looked like a success:** `"ok": true` at the top, exit
   code 0.
3. **Quill does not notice old code.** A hot reload that failed to compile
   left the app on the old build, and Quill answered from it.
4. **Quill was not in the manual**, only in the tool's README.
5. Lists of the app's own types printed as `Instance of 'Repo'`; `see`
   left out a field's hint; a refused call had no status; there was no way
   to see how the screen looks.

About the guide: nothing says that `where:` on a paged list stops it
loading, how to reload without a keyboard, or which device `flutter run`
picks.

## What changed because of it

* Secrets are never printed: what is kept with `secret(...)` shows as set
  or not set, and state with a private-looking name has its text hidden.
* A `tap` or `enter` that finds nothing is `"ok": false` with exit code 1,
  and ends a chain of commands.
* `quill picture` saves a PNG of the screen.
* Values are written through their shapes, hints are listed, refused calls
  keep their status, and `--json` prints only the JSON lines.
* Quill has a page in the manual, and the guide explains starting the app
  and reloading it by signal.
* Still open: Quill does not know when a reload failed, and a filtered
  list does not load on. Both are in the known gaps.

## What this does and does not show

It shows one agent finishing one small, read-only feature and checking it
in a running app without help, on sample data, on one simulator. It does
not show how the screen looks on a device: the agent looked at two
pictures drawn by the tests, and nobody has seen the field with the
keyboard open. One run is one run.

## The agent's report, as it wrote it

Branch `example/triage-issue-search`, not committed. Device: the open
simulator, iPhone 18 Pro, iOS 27.0. Entry point: `lib/main_sample.dart` only.

### 1. Files changed

* `lib/issues/issues.dart`: `RepoIssues` has `search`, `matches`, `nothingFound`, `canSearchOlder`. The repository screen's list already lives in this class, so the search went here and not in `repos.dart`.
* `lib/repos/repo_screens.dart`: the field, the filter, the empty message, and three examples (`search`, `search finds nothing`, `nothing found so far`).
* `lib/texts.dart`: four texts, in English and Spanish.
* `test/logic_test.dart`: four tests.
* `QUILL_RUN.md`: this file.

**One addition you did not ask for:** a "Search older issues" button. It
shows only when nothing matches and GitHub has pages not loaded yet. A
filtered list with no rows stops loading pages, so in a repository with more
than 30 issues "No title contains that text" could be untrue. The button is
covered by a logic test and an example. It was **not** tried in the running
app, because the sample data has one page of issues.

### 2. The "done" checks

`fvm flutter test`

```
00:14 +306: examples/triage/test/check_test.dart: (tearDownAll)
FEATHERLINE_CHECK {"ok":true,"screens":7,"cases":224,"problems":[]}
00:15 +306: All tests passed!
```

`fvm flutter test test/check_test.dart`

```
00:14 +245: (tearDownAll)
FEATHERLINE_CHECK {"ok":true,"screens":7,"cases":224,"problems":[]}
00:14 +245: All tests passed!
```

`fvm dart run featherline_check:rules`

```
No rule is broken.
FEATHERLINE_RULES {"ok":true,"findings":[]}
```

`fvm dart analyze .` (extra): `No issues found!`

Check four is section 3. The logic tests were first run without the feature
and did not compile (`The getter 'search' isn't defined`); the check, run with
the examples but without the field, printed `"ok":false` with
`No input labelled \"Search\" is on screen.`

An earlier attempt to run three `flutter test` commands at the same time
failed in two of them before any test ran: `lipo: open() failed, errno=17
(File exists) for '.../build/native_assets/macos/objective_c.dylib'`. Two
`flutter test` runs in one package collide. Run alone, everything passed.

### 3. The five things, in the running app

Signing in came first. These are the first `FEATHERLINE_QUILL` lines for
`enter` and `tap "Sign in"`:

```sh
fvm dart run featherline_check:quill enter "Personal access token" "sample-token" + tap "Sign in" + see + state token + tap "Repositories" + see
```

```
FEATHERLINE_QUILL {"ok":true,"did":{"ok":true,"label":"Personal access token"},"screen":[{"role":"heading","label":"Triage"},{"role":"text","label":"Sign in with a GitHub personal access token. It is kept in the keychain of this device and sent only to GitHub."},{"role":"field","label":"Personal access token","value":"••••••••••••","tap":true},{"role":"button","label":"Sign in","tap":true}]}
FEATHERLINE_QUILL {"ok":true,"did":{"ok":true,"label":"Sign in"},"screen":[{"role":"heading","label":"Inbox"},{"role":"switch","label":"Unread only","on":false,"tap":true},{"role":"text","label":"Unread only"},{"role":"heading","label":"Today"},{"role":"button","label":"Input loses focus when the keyboard language changes\npuffpuff/featherline · Mentioned · 1h","tap":true},{"role":"heading","label":"Yesterday"},{"role":"button","label":"feat: styles for Tile and Check\npuffpuff/featherline · Review requested · 5h","tap":true},{"role":"button","label":"Show the check report beside each example\npuffpuff/plume · Watching · 1d","tap":true},{"role":"heading","label":"Earlier"},{"role":"button","label":"v0.3.0\npuffpuff/featherline · Watching · 2d","tap":true},{"role":"button","label":"Docs: the quick start\npuffpuff/website · Author · 5d","tap":true},{"role":"button","label":"Inbox (2)","selected":true,"tap":true},{"role":"button","label":"Repositories","tap":true},{"role":"button","label":"Profile","tap":true}]}
```

**1. The repository screen with the search field.**

```sh
fvm dart run featherline_check:quill tap featherline + where + see + state issues.search
```

```
FEATHERLINE_QUILL {"ok":true,"where":{"path":"/repos/puffpuff/featherline","canGoBack":true},"screen":[{"role":"button","label":"Back","tap":true},{"role":"heading","label":"featherline"},{"role":"text","label":"puffpuff"},{"role":"button","label":"Star","tap":true},{"role":"button","label":"Show: Open","selected":true,"tap":true},{"role":"button","label":"Show: Closed","tap":true},{"role":"button","label":"Show: All","tap":true},{"role":"field","label":"Search","tap":true},{"role":"text","label":"4"},{"role":"button","label":"Input loses focus when the keyboard language changes\n#128 · leo · 3h","tap":true},{"role":"text","label":"11"},{"role":"button","label":"Add a date picker\n#127 · mika · 1d","tap":true},{"role":"text","label":"2"},{"role":"button","label":"feat: styles for Tile and Check\n#126 · ana-dev · 2d","tap":true},{"role":"button","label":"Document how the outbox orders writes\n#121 · sam · 7d","tap":true}]}
FEATHERLINE_QUILL {"ok":true,"state":{"issues.search":{"kind":"state","value":"","keptBy":"/repos/puffpuff/featherline"}}}
```

**2. A word in some titles.** Typed in capitals on purpose.

```sh
fvm dart run featherline_check:quill enter Search DATE + see + state issues.search
```

```
FEATHERLINE_QUILL {"ok":true,"where":{"path":"/repos/puffpuff/featherline","canGoBack":true},"screen":[{"role":"button","label":"Back","tap":true},{"role":"heading","label":"featherline"},{"role":"text","label":"puffpuff"},{"role":"button","label":"Star","tap":true},{"role":"button","label":"Show: Open","selected":true,"tap":true},{"role":"button","label":"Show: Closed","tap":true},{"role":"button","label":"Show: All","tap":true},{"role":"field","label":"Search","value":"DATE","tap":true},{"role":"text","label":"11"},{"role":"button","label":"Add a date picker\n#127 · mika · 1d","tap":true}]}
FEATHERLINE_QUILL {"ok":true,"state":{"issues.search":{"kind":"state","value":"DATE","keptBy":"/repos/puffpuff/featherline"}}}
```

**3. Switching Open / Closed with text in the field.** First `in`, which is
in one open and one closed title (lines for `enter` and `tap`):

```sh
fvm dart run featherline_check:quill enter Search in + tap Closed + see + state
```

```
FEATHERLINE_QUILL {"ok":true,"did":{"ok":true,"label":"Search"},"screen":[{"role":"button","label":"Back","tap":true},{"role":"heading","label":"featherline"},{"role":"text","label":"puffpuff"},{"role":"button","label":"Star","tap":true},{"role":"button","label":"Show: Open","selected":true,"tap":true},{"role":"button","label":"Show: Closed","tap":true},{"role":"button","label":"Show: All","tap":true},{"role":"field","label":"Search","value":"in","tap":true},{"role":"text","label":"4"},{"role":"button","label":"Input loses focus when the keyboard language changes\n#128 · leo · 3h","tap":true}]}
FEATHERLINE_QUILL {"ok":true,"did":{"ok":true,"label":"Show: Closed"},"screen":[{"role":"button","label":"Back","tap":true},{"role":"heading","label":"featherline"},{"role":"text","label":"puffpuff"},{"role":"button","label":"Star","tap":true},{"role":"button","label":"Show: Open","tap":true},{"role":"button","label":"Show: Closed","selected":true,"tap":true},{"role":"button","label":"Show: All","tap":true},{"role":"field","label":"Search","value":"in","tap":true},{"role":"text","label":"3"},{"role":"button","label":"Text in a row overflows in Spanish\n#119 · leo · 16d","tap":true}]}
```

The sample has a single closed issue, so that alone does not prove the text
still narrows Closed. `date` is in an open title and in no closed one. The
app was on Closed when this started:

```sh
fvm dart run featherline_check:quill enter Search date + tap Open + tap All
```

```
FEATHERLINE_QUILL {"ok":true,"did":{"ok":true,"label":"Search"},"screen":[{"role":"button","label":"Back","tap":true},{"role":"heading","label":"featherline"},{"role":"text","label":"puffpuff"},{"role":"button","label":"Star","tap":true},{"role":"button","label":"Show: Open","tap":true},{"role":"button","label":"Show: Closed","selected":true,"tap":true},{"role":"button","label":"Show: All","tap":true},{"role":"field","label":"Search","value":"date","tap":true},{"role":"text","label":"No title contains that text"}]}
FEATHERLINE_QUILL {"ok":true,"did":{"ok":true,"label":"Show: Open"},"screen":[{"role":"button","label":"Back","tap":true},{"role":"heading","label":"featherline"},{"role":"text","label":"puffpuff"},{"role":"button","label":"Star","tap":true},{"role":"button","label":"Show: Open","selected":true,"tap":true},{"role":"button","label":"Show: Closed","tap":true},{"role":"button","label":"Show: All","tap":true},{"role":"field","label":"Search","value":"date","tap":true},{"role":"text","label":"11"},{"role":"button","label":"Add a date picker\n#127 · mika · 1d","tap":true}]}
FEATHERLINE_QUILL {"ok":true,"did":{"ok":true,"label":"Show: All"},"screen":[{"role":"button","label":"Back","tap":true},{"role":"heading","label":"featherline"},{"role":"text","label":"puffpuff"},{"role":"button","label":"Star","tap":true},{"role":"button","label":"Show: Open","tap":true},{"role":"button","label":"Show: Closed","tap":true},{"role":"button","label":"Show: All","selected":true,"tap":true},{"role":"field","label":"Search","value":"date","tap":true},{"role":"text","label":"11"},{"role":"button","label":"Add a date picker\n#127 · mika · 1d","tap":true}]}
```

**4. Nothing matches.** The last line is the field emptied again.

```sh
fvm dart run featherline_check:quill enter Search zebra + see + state issues.search + enter Search ""
```

```
FEATHERLINE_QUILL {"ok":true,"where":{"path":"/repos/puffpuff/featherline","canGoBack":true},"screen":[{"role":"button","label":"Back","tap":true},{"role":"heading","label":"featherline"},{"role":"text","label":"puffpuff"},{"role":"button","label":"Star","tap":true},{"role":"button","label":"Show: Open","tap":true},{"role":"button","label":"Show: Closed","tap":true},{"role":"button","label":"Show: All","selected":true,"tap":true},{"role":"field","label":"Search","value":"zebra","tap":true},{"role":"text","label":"No title contains that text"}]}
FEATHERLINE_QUILL {"ok":true,"state":{"issues.search":{"kind":"state","value":"zebra","keptBy":"/repos/puffpuff/featherline"}}}
FEATHERLINE_QUILL {"ok":true,"did":{"ok":true,"label":"Search"},"screen":[{"role":"button","label":"Back","tap":true},{"role":"heading","label":"featherline"},{"role":"text","label":"puffpuff"},{"role":"button","label":"Star","tap":true},{"role":"button","label":"Show: Open","tap":true},{"role":"button","label":"Show: Closed","tap":true},{"role":"button","label":"Show: All","selected":true,"tap":true},{"role":"field","label":"Search","tap":true},{"role":"text","label":"4"},{"role":"button","label":"Input loses focus when the keyboard language changes\n#128 · leo · 3h","tap":true},{"role":"text","label":"11"},{"role":"button","label":"Add a date picker\n#127 · mika · 1d","tap":true},{"role":"text","label":"2"},{"role":"button","label":"feat: styles for Tile and Check\n#126 · ana-dev · 2d","tap":true},{"role":"button","label":"Document how the outbox orders writes\n#121 · sam · 7d","tap":true},{"role":"text","label":"3"},{"role":"button","label":"Text in a row overflows in Spanish\n#119 · leo · 16d","tap":true}]}
```

**5. Back, and open it again.** Lines: `enter`, `back`, `see` after opening
again, `state`.

```sh
fvm dart run featherline_check:quill enter Search in + back + where + tap featherline + see + state issues.search
```

```
FEATHERLINE_QUILL {"ok":true,"did":{"ok":true,"label":"Search"},"screen":[{"role":"button","label":"Back","tap":true},{"role":"heading","label":"featherline"},{"role":"text","label":"puffpuff"},{"role":"button","label":"Star","tap":true},{"role":"button","label":"Show: Open","tap":true},{"role":"button","label":"Show: Closed","tap":true},{"role":"button","label":"Show: All","selected":true,"tap":true},{"role":"field","label":"Search","value":"in","tap":true},{"role":"text","label":"4"},{"role":"button","label":"Input loses focus when the keyboard language changes\n#128 · leo · 3h","tap":true},{"role":"text","label":"3"},{"role":"button","label":"Text in a row overflows in Spanish\n#119 · leo · 16d","tap":true}]}
FEATHERLINE_QUILL {"ok":true,"where":{"path":"/","canGoBack":false},"screen":[{"role":"heading","label":"Repositories"},{"role":"field","label":"Filter","tap":true},{"role":"text","label":"★ 1.28K · Dart"},{"role":"button","label":"featherline\nA small layer on Flutter, built so people and agents write whole apps with little code.","tap":true},{"role":"text","label":"★ 342 · Dart"},{"role":"button","label":"plume\nEvery screen of an app, at any size, theme and language.","tap":true},{"role":"text","label":"★ 12 · Shell"},{"role":"button","label":"dotfiles\nana-dev","tap":true},{"role":"text","label":"★ 0 · Private"},{"role":"button","label":"notes\nPrivate notes and drafts.","tap":true},{"role":"text","label":"★ 58 · TypeScript"},{"role":"button","label":"website\nfeatherline.puffpuff.dev","tap":true},{"role":"button","label":"Inbox (2)","tap":true},{"role":"button","label":"Repositories","selected":true,"tap":true},{"role":"button","label":"Profile","tap":true}]}
FEATHERLINE_QUILL {"ok":true,"where":{"path":"/repos/puffpuff/featherline","canGoBack":true},"screen":[{"role":"button","label":"Back","tap":true},{"role":"heading","label":"featherline"},{"role":"text","label":"puffpuff"},{"role":"button","label":"Star","tap":true},{"role":"button","label":"Show: Open","selected":true,"tap":true},{"role":"button","label":"Show: Closed","tap":true},{"role":"button","label":"Show: All","tap":true},{"role":"field","label":"Search","tap":true},{"role":"text","label":"4"},{"role":"button","label":"Input loses focus when the keyboard language changes\n#128 · leo · 3h","tap":true},{"role":"text","label":"11"},{"role":"button","label":"Add a date picker\n#127 · mika · 1d","tap":true},{"role":"text","label":"2"},{"role":"button","label":"feat: styles for Tile and Check\n#126 · ana-dev · 2d","tap":true},{"role":"button","label":"Document how the outbox orders writes\n#121 · sam · 7d","tap":true}]}
FEATHERLINE_QUILL {"ok":true,"state":{"issues.search":{"kind":"state","value":"","keptBy":"/repos/puffpuff/featherline"}}}
```

**No writes.** `fvm dart run featherline_check:quill calls + ...` listed ten calls, all `GET`:

```
FEATHERLINE_QUILL {"ok":true,"calls":[{"method":"GET","url":"https://api.github.com/user","at":"2026-12-28T02:09:25.808051","status":200,"error":null,"ms":2,"waiting":false},{"method":"GET","url":"https://api.github.com/notifications?all=true&per_page=30","at":"2026-12-28T02:09:25.815509","status":200,"error":null,"ms":6,"waiting":false},{"method":"GET","url":"https://api.github.com/user/repos?sort=pushed&per_page=30","at":"2026-12-28T02:09:25.819090","status":200,"error":null,"ms":6,"waiting":false},{"method":"GET","url":"https://api.github.com/notifications?page=2","at":"2026-12-28T02:09:26.037755","status":200,"error":null,"ms":0,"waiting":false},{"method":"GET","url":"https://api.github.com/user/starred/puffpuff/featherline","at":"2026-12-28T02:09:48.531165","status":null,"error":"Not Found","ms":278,"waiting":false},{"method":"GET","url":"https://api.github.com/repos/puffpuff/featherline/issues?state=open&per_page=30","at":"2026-12-28T02:09:48.533241","status":200,"error":null,"ms":276,"waiting":false},{"method":"GET","url":"https://api.github.com/repos/puffpuff/featherline/issues?state=closed&per_page=30","at":"2026-12-28T02:09:58.238766","status":200,"error":null,"ms":42,"waiting":false},{"method":"GET","url":"https://api.github.com/repos/puffpuff/featherline/issues?state=all&per_page=30","at":"2026-12-28T02:10:16.631258","status":200,"error":null,"ms":12,"waiting":false},{"method":"GET","url":"https://api.github.com/user/starred/puffpuff/featherline","at":"2026-12-28T02:10:26.067440","status":null,"error":"Not Found","ms":35,"waiting":false},{"method":"GET","url":"https://api.github.com/repos/puffpuff/featherline/issues?state=open&per_page=30","at":"2026-12-28T02:10:26.068398","status":200,"error":null,"ms":34,"waiting":false}]}
```

### 4. Starts of Quill

11 starts. Wall time of each, commands included:

| # | Commands given | Seconds |
|---|---|---|
| 1 | 2 (`flutter test` was running beside it) | 2.2 |
| 2 | 6, with sign-in | 12.6 |
| 3 | 4 | 3.2 |
| 4 | 3 | 5.2 |
| 5 | 4 | 4.4 |
| 6 | 3 | 6.2 |
| 7 | 4 | 4.1 |
| 8 | 6 | 6.0 |
| 9 | 3 | 2.6 |
| 10 | 1, a `tap` that finds nothing | 2.2 |
| 11 | 1, `where` | 0.9 |

A bare start is about one second, less than the task and the guide suggest.
Most of the rest of the time is spent in the commands themselves, mainly
`enter` and `tap`.

### 5. What the guide did not tell me

* **`where:` with a list that has more pages.** Neither the guide nor
  `docs/state/lists-that-load-page-by-page.md` says that an empty filtered
  list stops loading. Found in `packages/featherline/lib/src/ui/components.dart`
  (`PagedList.list`, `ListOf.asSliver`, `_rowAt`).
* **Quill is not in `docs/` at all**: `grep -rni quill docs` finds nothing. The
  guide has five lines on it. The full list of commands, including `where` and
  `run`, and that state in a class is listed as `issues.search`, is in
  `packages/featherline_check/README.md`.
* **Which device.** With several devices connected, I expected `flutter run`
  to need `-d`, so I added `-d <simulator id>` from `flutter devices`. I did
  not try the command without it.
* **How to reload without a keyboard.** The task gave the `kill -USR1` signal
  and `--pid-file`; the guide has neither.
* **Pictures show an example before its steps.** `repos-owner-repo__search.png`
  has an empty field. To picture a search, put the text in with
  `kept(...)` and `withValue`, as `nothing found so far` does.

### 6. What got in the way with Quill

1. **A failed `tap` looks like a success.** The top level says `"ok":true` and
   the exit code is 0; only `did.ok` is false. The README says the line holds
   `"ok": false` when something cannot be done. Unknown *state* does behave
   that way (`"ok":false`, exit code 1).

   ```sh
   fvm dart run featherline_check:quill tap "No such button"
   ```

   ```
   FEATHERLINE_QUILL {"ok":true,"did":{"ok":false,"problem":"Nothing on screen named \"No such button\" can do that."},"screen":[{"role":"button","label":"Back","tap":true},{"role":"heading","label":"featherline"},{"role":"text","label":"puffpuff"},{"role":"button","label":"Star","tap":true},{"role":"button","label":"Show: Open","selected":true,"tap":true},{"role":"button","label":"Show: Closed","tap":true},{"role":"button","label":"Show: All","tap":true},{"role":"field","label":"Search","tap":true},{"role":"text","label":"4"},{"role":"button","label":"Input loses focus when the keyboard language changes\n#128 · leo · 3h","tap":true},{"role":"text","label":"11"},{"role":"button","label":"Add a date picker\n#127 · mika · 1d","tap":true},{"role":"text","label":"2"},{"role":"button","label":"feat: styles for Tile and Check\n#126 · ana-dev · 2d","tap":true},{"role":"button","label":"Document how the outbox orders writes\n#121 · sam · 7d","tap":true}]}
   ```

   Wanted: top-level `"ok":false`, exit code 1, and the rest of a `+` chain
   not run.

2. **Quill does not say when the app runs old code.** My first hot reload
   failed to compile, and starts 1 and 2 then answered `"ok":true` from the old
   build. Only the output of `flutter run` showed it. The cause was mine: I
   edited two files while the first build was compiling, and Flutter took them
   as already built. `touch` on the files and another reload fixed it.
   Wanted: a `reload` command that reports the compiler's errors, or a warning
   when source files are newer than the last good reload. (`reload <name>`
   today means fetching a resource.)

3. **The secret token is printed in the clear.** `see` hides the password field
   as dots, but `state` prints the value kept with `secret(...)`. Here it is a
   made-up token; in the real app it would be a real one, in an agent's log.

   ```
   FEATHERLINE_QUILL {"ok":true,"state":{"token":{"kind":"stored","key":"token","value":"sample-token","in":"package:triage_example/session/session.dart"}}}
   ```

   Wanted: secrets shown as set or not set.

4. **The issues list itself cannot be read.** `RepoIssues.list` is a getter
   over a private map, so the list on screen, its status and `hasMore` are not
   in `state`. `see` was enough here.

   ```
   FEATHERLINE_QUILL {"ok":false,"problem":"The app has no state called issues.list, at the top level of its files or kept by an open screen."}
   ```

5. **Lists of my own types say nothing**: `"data":["Instance of 'Repo'", ...]`.
   Types with a `shape` could be printed through it.
6. **`see` leaves out the hint** of an empty field, so "Words in the title"
   could not be confirmed in the running app.
7. **A refused call has no status.** The star's 404 shows as
   `"status":null,"error":"Not Found"`.
8. **`tap` and `enter` already print the screen**, so `+ see` after them, as the
   task suggests, prints it twice. A short form without the pretty-printed copy
   would help too: everything is printed once for people and once as JSON.
9. **No picture.** Quill lists what is on screen, not how it looks. A command
   that saves a screenshot would close the gap in section 7.

### 7. Could I finish without a person looking at the screen?

Yes, for what the feature does: all five points were seen through Quill, and
no person was needed.

Not proved by Quill: how it looks on the device. I looked at two pictures from
`flutter test` (`search` and `nothing found so far`, phone, light, English), and
the layout was right in both. Spanish, dark and tablet were covered by the
check, not looked at. I did not look at the simulator, so the field with the
real iOS keyboard open is unseen.
