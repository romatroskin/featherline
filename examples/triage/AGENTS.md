# Triage: a guide for agents

Triage is a GitHub client built with Featherline. Read
[`packages/featherline/AGENTS.md`](../../packages/featherline/AGENTS.md)
first: its rules and recipes all apply here. This file adds what is
particular to this app.

## Where things are

| Need | File |
|---|---|
| A type GitHub sends, and its shape | `lib/github/models.dart` |
| A call to GitHub | `lib/github/client.dart` (the server is `github`) |
| The stand-in for GitHub, and sample data | `lib/github/sample_server.dart` |
| Who is signed in | `lib/session/session.dart` (`session`, `account`, `token`) |
| A feature's logic and screens | `lib/<feature>/<feature>.dart`, `lib/<feature>/<feature>_screens.dart` |
| Every text | `lib/texts.dart`, English and Spanish |
| Icons | `lib/icons.dart` (code points of `cupertino_icons`) |
| The app's own components | `lib/widgets.dart` |
| Every screen, for the check and the gallery | `allScreens` in `lib/main.dart` |

## Conventions

* An example of a signed-in screen starts from `signedInOnSamples()`, so
  it loads sample data the real way, through the stand-in.
* A new GitHub route needs: a function in `client.dart`, a route in
  `sample_server.dart` answering in GitHub's format, and a logic test.
* The stand-in remembers what was written to it within a run (for example
  which notifications were read), so a list fetched again agrees with what
  the user did. `resetSampleServer()` clears that between tests.
* Logic tests are in `test/logic_test.dart` and use `signIn()`, `show()` and
  `settle()` defined at its top.
* The real GitHub is never called from tests.

## Commands

Run from `examples/triage`:

```sh
dart test/logic_test.dart            # logic only: needs no Flutter, see below
flutter test test/logic_test.dart    # the same, through Flutter
flutter test                         # logic, the app end to end, and the check
dart analyze .
```

The logic imports nothing from Flutter, so its tests can run on a machine
with only Dart, given a stand-in for `package:flutter_test` that provides
`test`, `group` and `expect`. The widget tests and the check need Flutter;
if you cannot run them, say so in your report.
