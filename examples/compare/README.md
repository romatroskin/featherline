# One feature, built both ways

The same feature built twice: once with Featherline, once with a usual
Flutter stack. Both sides pass the same list of behaviour tests, and both
run on CI. The numbers below come from `tool/count_lines.py`.

## The feature

* Sign in with a GitHub token. It is checked with the server and kept in
  the device's secure storage. A wrong token and a lost connection are
  each explained in words.
* The user's repositories, thirty at a time. The next page loads as the
  end scrolls into view; pulling down refreshes.
* Loading, failure with "Try again", and empty states.
* The list is kept on the device: it shows at the next start without a
  connection, and stays on screen when a refresh fails.
* A filter by name.
* One repository on its own screen, at `/repos/:owner/:name`. Asked for
  while signed out, it shows after signing in.
* Sign out forgets the token, the list and what was kept. An answer of
  401 from any call signs out.

## The two sides

| | Featherline | Usual stack |
|---|---|---|
| Folder | [`featherline/`](featherline) | [`classic/`](classic) |
| Packages the app names | `featherline` | `flutter_riverpod`, `dio`, `go_router`, `shared_preferences`, `flutter_secure_storage`, `material_ui` |
| App code, lines | **111** | **606** |
| App code, files | 3 | 9 |
| Test code, lines | 183 | 263 |
| Behaviour tests | 11 | 12 |
| On-screen test | 1 | 1 |
| Screens checked in every state | 13 examples, 40 cases, by the check tool | none |

A line counts when it is not blank and not only a comment. Both sides are
formatted by `dart format` at the same width. The usual stack uses no code
generation; with it the model would be shorter and a build step would be
added.

Featherline's side also has 44 lines of sample data in `lib/samples.dart`,
which its examples load from. The other side keeps its fake server under
`test/` (67 lines), so neither is counted as app code.

## Where the lines go

| What | Featherline | Usual stack |
|---|---|---|
| The type and its JSON | 16 | 29 |
| Server calls, token on each, 401 signs out, errors in words | 9 | 93 |
| Who is signed in, sign-in, sign-out | 15 | 32 |
| The list: pages, cache, refresh, filter | 7 | 118 |
| Routes and the sign-in guard | 2 | 46 |
| Three screens | 59 | 261 |
| Start-up | 3 | 27 |

Counts on the Featherline side are approximate within its two files; the
totals above are exact.

## What the difference is made of

* **Paging, caching and refresh are written by hand** on the usual side:
  a state class with `copyWith`, a notifier with `build`, `refresh` and
  `loadMore`, and a cache class. On the Featherline side they are
  `session.paged(..., cache: 'repos')`.
* **The list screen draws its own states**: a scroll listener, a footer
  for the next page, a pull-to-refresh wrapper, and widgets for loading,
  failure and empty. `repos.list(...)` does all of these.
* **Sign-out is a list of things to remember.** The usual side clears the
  token, the cache and the filter one by one, and each new piece of user
  data must be added there. A scope forgets everything made through it.
* **The guard is a redirect** that must carry where the user was going.
  `requires: signedIn` shows the sign-in screen in place and reveals the
  asked-for screen afterwards.

## What happened while building them

Kept here because it is part of the comparison.

* **Usual side, one real bug.** After a failed first load the provider
  still held the empty list from before signing in, so the screen showed
  "No repositories" instead of the error with "Try again". The behaviour
  test caught it.
* **Usual side, test set-up.** The HTTP client does its work outside the
  widget test's clock, so the on-screen test needed a helper that gives
  it real time between frames.
* **Featherline side, one mistake.** The page was titled "Sign in" like
  its button, so a walk-through step tapped the title. The check tool
  reported the failed step.
* **Featherline side, two tests rewritten.** A list that has been shown
  once keeps itself fresh when the user signs in again, which two tests
  had not allowed for.

## What this does not show

* **Both sides were written by the same author**, who also wrote
  Featherline. The usual side is meant to be idiomatic and as short as it
  can honestly be. If you can make it shorter without changing what it
  does, that is a correction worth sending.
* **Lines are not time**, and neither side was timed.
* **Nothing here measures speed, memory or app size.**
* **The usual side gets things Featherline does not have**: Material's
  look, text selection handles, and a large body of documentation and
  people who know it.
* **One feature.** It was chosen because sign-in, a server and offline
  are where Featherline is meant to help most. A screen of static content
  would differ far less.

## Running them

```sh
python3 tool/count_lines.py                      # from the repository root
cd examples/compare/featherline && flutter test
cd examples/compare/classic && flutter test
```

## A third copy, moved by an agent

`migrated/` is the classic side after an agent moved it to Featherline
from the guides, without seeing `featherline/`. It is kept as the agent
left it. The run is written up in
[`docs/agent-runs/migrate.md`](../../docs/agent-runs/migrate.md).

