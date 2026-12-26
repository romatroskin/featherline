# An agent adds a feature: starring a repository

The first test of the claim that an agent can build a feature in a
Featherline app from the guide alone. One run, one task, reported as it
went, including what went wrong.

## The set-up

* **The agent:** a fresh session with no knowledge of this project.
* **What it was given:** the two guides (`packages/featherline/AGENTS.md`,
  269 lines together with `examples/triage/AGENTS.md`) and this brief:

  > Add starring a repository to the Triage app. On a repository's screen
  > the user can star the repository and take the star away again. It must
  > work offline: the change shows at once and reaches GitHub when there is
  > a connection.

* **What it could run:** the logic tests and static analysis. The machine
  had no Flutter, so the widget tests and the check ran afterwards on CI.

## What it did

| | |
|---|---|
| Time | 4 minutes 7 seconds |
| Tool calls | 15 |
| App code | 168 lines added in 6 files |
| Tests | 7 logic tests, 3 screen examples (2 with walk-throughs), the end-to-end test extended |
| Logic tests | 26 of 26 passing on its second run (the first had a fault in a new test, not in the app) |
| Hand edits to its code before merging | none |

It read the app's own files and, beyond the guides, four files of the
framework's source. It did not read the framework's README.

The feature: a Star / Unstar button on the repository screen. Whether a
repository is starred is read from GitHub and kept on the device. A tap
shows at once, adjusts the count in the list, and goes through one queued
write, so it survives being offline and is dropped on sign-out.

## What happened on CI

1. **Failed: 44 contrast problems.** Not the agent's fault. The button is
   disabled until the app knows whether the repository is starred, and the
   check tool judged it in the first frame of its fade to enabled. The
   check now waits for fades to finish.
2. **Failed: 4 overflow problems, on another screen.** With the check
   waiting properly, it found a bug that had been there unseen: two long
   labels on an issue did not fit a phone. Rows can now wrap.
3. **Passed:** 7 screens, 184 cases, no problems.

## Against the real GitHub

On the iOS simulator with a real account: the button read "Star" for an
unstarred repository, a tap changed it to "Unstar" and the account then
appeared among the repository's stargazers, and a second tap removed it.
The code had only ever met the stand-in server before.

## What the agent said was wrong

About the guide:

* The recipe for an offline write could not work as written: it sent too
  little for the server to act on.
* It had to find in the source: how to read an answer given by status
  alone, what happens to a refused write, how walk-through steps match
  text, and when a test must settle before flushing.

All corrected in the guide.

About the framework:

* No hook for a refused write. It worked around this by watching the list
  of failed writes from the screen. **Fixed since:** `queued(onRejected:)`,
  which made its code shorter.
* Waiting writes cannot be merged: star, unstar, star sends three requests.
* An example cannot override state a screen makes with `keep`, so the
  button has no "loading" or "failed" example.

Both fixed since: `queued(about:)` sends only the last of several waiting
writes about the same thing, and `kept` lets an example set a screen's own
state.

## What this does and does not show

It shows that one agent, with a short guide, added a real feature with
offline behaviour and tests in about four minutes, that the result worked
against the real server without edits, and that the check caught problems
nobody had seen.

It does not show that this is faster than the usual Flutter stack; that
comparison has not been made yet. It is one run of one task, by an agent
of the same family as the one that helped write the framework, and it read
framework source the guide should have made unnecessary.
