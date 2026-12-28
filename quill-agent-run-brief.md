# Task: search issues by title in Triage, and prove it works on the simulator

You are working in the Featherline repository, in the example app
`examples/triage`. Nobody will look at the screen for you. You have a tool,
Quill, that lets you look at the running app and press things yourself.
This run is a test of whether that is enough, so use it and report
honestly where it was not.

## Before you write anything

1. Read `packages/featherline/AGENTS.md`. It is the guide for building with
   Featherline, and it has the commands, including Quill's.
2. Read `examples/triage/lib/repos/repos.dart` and
   `examples/triage/lib/repos/repo_screens.dart`. The feature goes there.
3. Run `dart run featherline_check:map` in `examples/triage` to see the
   app's screens, state and server calls.

Do not read the other example apps or the framework's source to find out
how something is done. If the guide and the manual in `docs/` do not tell
you, that is a finding: write it down, then look.

## The feature

On the repository screen (the one that lists a repository's issues, with
the Open / Closed choice), add a search field above the list.

* Typing in it shows only the issues whose title contains the text,
  whatever the capitals.
* It works together with Open / Closed: both narrow the list.
* An empty field shows everything, as now.
* When nothing matches, the screen says so in words of its own, not the
  words for a repository that has no issues.
* The text is kept for one visit of the screen: leaving the screen and
  coming back starts with an empty field.
* Every text the user reads goes in `lib/texts.dart`, in every language
  the app has.

Nothing is sent to GitHub by this feature. Do not add, change or use any
call that writes to GitHub.

## Done means all of these

1. `flutter test` passes in `examples/triage`, including a logic test for
   the search and an example of the screen with a search that matches and
   one that matches nothing.
2. `flutter test test/check_test.dart` prints `"ok": true`.
3. `dart run featherline_check:rules` reports nothing.
4. **You have used the feature in the running app through Quill** and seen
   it work. See the next section.

## Trying it in the running app

Start the app on the iOS simulator that is already open. It is already
signed in; the token is kept on the simulator.

```sh
cd examples/triage
fvm flutter run --vmservice-out-file=.dart_tool/quill_uri --pid-file=.dart_tool/flutter.pid
```

Run that in the background and wait until it says the app is running.
After you change code, hot reload by sending the signal Flutter listens
for, instead of pressing `r`:

```sh
kill -USR1 $(cat .dart_tool/flutter.pid)    # hot reload
kill -USR2 $(cat .dart_tool/flutter.pid)    # hot restart
```

Then look and press with Quill. Give it several commands at once, with `+`
between them, because starting it is slow:

```sh
fvm dart run featherline_check:quill see + state
fvm dart run featherline_check:quill tap "<name of a control>" + see
fvm dart run featherline_check:quill enter "<name of the field>" "<text>" + see + state
```

Show, with Quill's own output, each of these:

1. The repository screen with the search field on it.
2. After typing a word that is in some titles: only those issues are
   listed, and the state that holds the search text has that text.
3. After switching Open / Closed with text still in the field: both apply.
4. After typing something that matches nothing: the screen says so.
5. After going back and opening the repository again: the field is empty.

If the signed-in account has no repository with enough issues to show
this, say so and stop there for this section. Do not create issues.

## Rules for this run

* Work on a new branch. Do not commit to `main`, do not push, and do not
  open a pull request. Leave the work in the folder.
* Change only files under `examples/triage`.
* Do not paste, print or move the GitHub token, and do not read it out of
  the simulator.
* If Quill fails, gives a wrong answer, is missing a command you needed,
  or is too slow to work with, that is the most useful thing this run can
  find. Write down the exact command and what it printed.

## Your report

Write it to `examples/triage/QUILL_RUN.md`:

1. The files you changed.
2. Every command you ran for the four "done" checks and what each printed
   on its last lines, copied, not retold.
3. For each of the five things to show in the running app: the Quill
   command and its `FEATHERLINE_QUILL` line, copied.
4. How many times you started Quill, and roughly how long each start took.
5. Everything the guide did not tell you, and where you found it instead.
6. Everything about Quill that got in your way, and what you would want
   it to do.
7. A plain answer: could you finish without a person looking at the
   screen? If not, what exactly did you need a person for?

Never report a check you did not run, or a result you did not see.
