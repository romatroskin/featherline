# An agent moves an app to Featherline

The test of the claim that an existing app can be moved by an agent from
the guides. One run, reported as it went, including what the guides
lacked.

## The set-up

* **The app:** `examples/compare/classic`, the comparison's usual-stack
  side: Riverpod, dio, go_router, Material, shared_preferences and
  flutter_secure_storage. 720 lines in 9 files, with 12 behaviour tests
  and one on-screen test.
* **The agent:** a fresh session with no knowledge of this project.
* **What it was given:** `MIGRATING.md`, `packages/featherline/AGENTS.md`
  and a copy of the app in `examples/compare/migrated`. It was forbidden
  to read the hand-written Featherline side of the comparison. It was
  allowed to read the framework and the other examples, on condition
  that it noted each time the guides had not been enough.
* **What it could run:** static analysis and the logic tests. The machine
  had no Flutter, so the on-screen test, the check and the pictures ran
  afterwards on CI.

## What it did

| | |
|---|---|
| Time | 6 minutes 17 seconds |
| Tool calls | 28 |
| App code | 720 lines in 9 files → 388 in 10 (317 without the stand-in server, which moved from `test/` to `lib/`) |
| Packages | six removed (dio, flutter_riverpod, flutter_secure_storage, go_router, material_ui, shared_preferences), one added |
| Behaviour tests | 12 of 12 passing on its first run, under the same names |
| Hand edits to its code | none |

## What happened on CI

Passed on the first run: the on-screen test (sign in, filter, open a
repository, sign out), the check (3 screens, 72 cases, no problems), 18
pictures, and the 12 behaviour tests.

## What changed for a user

The agent reported these itself:

* The sign-in button no longer shows a spinner while it works; it is
  disabled.
* The seed colour of the Material theme was dropped for the default
  colours.
* The empty and failed states of the list are the framework's own.
* A token saved by the old app is not read, so a user of the old app
  would sign in once more.
* Whether Enter submits the sign-in form was not verified.

## What had to change in the tests

Names and what is asserted stayed. The form changed where dio's types
were named (a `DioException` with status 404 became a `ServerError` with
status 404; "is offline" became `Offline`), where sign-in became a form
(`submit()` returns false and the same text is given), and in the test
of a restart, which is acted out by letting the list go and opening
copies of the stores, since a top-level list cannot be made twice.

## What the guides lacked

The agent's verdict: the two guides alone would not have produced a
compiling app; `examples/triage` was needed as a pattern for nearly
every file. Its 21 points, grouped:

* **No starting files:** `main.dart` and `App`, the check test, the
  pictures test, shared example set-up.
* **No test scaffolding:** how to put the stand-in in place, reset
  between tests, stand in for a screen, or test the app on screen.
* **No sign-in flow:** checking a token before keeping it, a form with a
  submit error, turning failures into words.
* **Errors documented three different ways** in three places.
* **The surface of a list and a resource** was not listed: reload, load
  more, peek, the example overrides, filtering on screen.
* **Migration blind spots:** the app root and theme, `.family` done
  testably, data already on users' devices, what to do without Flutter.
* **The survey** did not list `material_ui`.

These were fixed in the guides after the run.

About the framework, still open: a stand-in server cannot fail one route
or answer 401 to everything without a wrapper; a form's submit error
cannot be set from an example; there is no documented way to submit a
form from the keyboard.

## A second run, on the fixed guides

To test the fixes, a second fresh agent did the same task with the
example apps off limits. It could open the framework's README and source
only when stuck, and had to log each time.

| | First run | Second run |
|---|---|---|
| Could read the example apps | yes, and leaned on them | no |
| Time | 6 min 17 s | 3 min 35 s |
| Tool calls | 28 | 13 |
| App code after | 388 lines | 328 lines |
| Lookups beyond the guides | an example for nearly every file | one: 40 lines of source |
| Logic tests | 12 of 12, first run | 12 of 12, after one fix |
| CI | passed first time | passed first time (3 screens, 68 cases, 17 pictures) |

Its one lookup was how a stand-in route reads its request. Its one fix
was a header name: names reach a stand-in in lower case, which the guide
did not say. It also found two lines in the new sign-in recipe that did
not compile cleanly. All three are now in the guide.

Its verdict on whether the guides alone were enough: "No, but nearly."
Its result is not kept in the repository; the first run's is.

## What this run does not show

One small app, one run. The app had been written for the comparison, so
it was tidy and well tested; a real app is neither. Nobody has yet run
the migrated app on a device, and the pictures were taken but not looked
at.
