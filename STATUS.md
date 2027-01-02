# Featherline status

Last updated: 2027-01-02.

The handover note for whoever, person or agent, picks the project up
next. Keep it current: when something here is confirmed or disproved,
move it between the sections below, with the evidence.

## Where things are

* Repository: `romatroskin/featherline` on GitHub, public. It was created
  as `romatroskin/kite`, and the owner's local folder is still named `kite`.
* Website: `https://featherline.puffpuff.dev`, built from `docs/` by
  `site/` and served by Cloudflare. The Kites example is served from it
  at `/kites`.
* Published on pub.dev under the verified publisher `puffpuff.dev`, nine
  packages: `featherline`, `featherline_check`, `featherline_html`,
  `featherline_plume`, `featherline_notifications`,
  `featherline_background`, `featherline_push_apple`,
  `featherline_push_firebase` and `featherline_push_onesignal`. Each
  package's `CHANGELOG.md` has its versions.
* A release is a version bump merged to `main` and a tag
  `<package>-v<version>` pushed by the owner, one tag per push;
  `.github/workflows/publish.yml` publishes it. `CONTRIBUTING.md` has the
  steps.
* Developed against Flutter 3.50.4 and Dart 3.14, pinned in `.fvmrc`.
* Where it is going: `docs/project/roadmap.md`.

## What is built

* **The framework** (`packages/featherline`): state, computed values and
  effects; resources, lists that load page by page and one resource per
  key; forms; saved state and secrets; the signed-in scope; the server
  client with a stand-in, cancelling, uploads and downloads, both of which
  go on from where they stopped (an upload with a server that speaks
  tus); queued writes that work offline; permissions;
  screens, guards, tabs, dialogs, sheets, drawer and toast; the
  primitives in `docs/project/primitives.md` and the components built
  from them; tokens and styles; motion, also led by a scroll; Markdown;
  languages and formatting.
* **The same app as web pages** (`packages/featherline_html`): each
  primitive has a twin that writes HTML, a site is written out or served,
  and a page is live in the browser. Still called a preview.
* **The tools** (`packages/featherline_check`): the check over every
  example of every screen, pictures of them, the rules, a map of an app,
  the doctor for platform files, the survey for a migration, Preen, and
  Quill, which reads and drives an app while it runs.
* **Plume** (`packages/featherline_plume`), the gallery;
  **notifications** (`packages/featherline_notifications`); **work in the
  background** (`packages/featherline_background`).
* **Push**: `push` is in the framework, with a stand-in for tests. Three
  carriers deliver it, each its own package: Apple's own service,
  Firebase and OneSignal.
* **Examples**: Kites (a shop that is an app and a website from one
  source), Triage (a GitHub client), Todo (the device), Showroom (one
  screen per kind of component), and Compare (one feature three ways).

## What is verified, and how

| What | Evidence |
|---|---|
| Tests | Continuous integration runs analysis, every package's tests, the check, and the written Kites site in a real browser (headless Chrome), on each pull request, on Linux. It has passed on every merged pull request. |
| Publishing | Every release since 0.2 was published by tag through the workflow. A package's first version is published by hand. |
| On the iOS simulator, by operating it through Quill | Showroom: every screen, in dark, and a sample in light. Kites: the whole shop, from the front page to a placed order and the account, in light and dark. Triage: inbox, repositories, issues, an issue with comments, a pull request, the profile (looked at, nothing written). Todo: date chooser, select, pager, back, time wheels. |
| On an Android emulator | Kites: the whole shop in light and dark, the cart and the sign-in kept across a restart; a debug and a release build. Firebase push with a real project: the token, a push in front and behind, a tap that opens its screen. |
| As a macOS app | Kites, in light and dark. |
| In headless Chrome | The Kites site: every check in `examples/kites/tool/browser_check.dart`, among them motion that follows the scroll, a tray that is pulled, rows moved by dragging, orders kept across reloads. |
| Work in the background | A real Android phone: a task ran on its own, what it saved was on the disk at the next start, and the app went on answering. A real iPhone (iOS 27.3): the app runs with the setup in the README, and a task asked for with `every`, started from Xcode's debugger, ran in 1.3 seconds and saved what it does. Before that, the same on an Android emulator, debug and release. |
| On real phones | Kites on an Android phone, light and dark: the shop to a placed order, the pages of parts. Kites on an iPhone: the front page, the cart, the More tab. |
| A screen that folds | A foldable emulator, half open: `Panes` puts a pane on each side of the fold, and a dialog opens on one side. |
| Found by looking, not by any check | A row's total that sat mid-row, a carried row cut off, a spinner stretched in a header, labels missing beside checks and switches, a chip's words off-centre. Each was fixed and looked at again. |
| Push through Apple's own service | On the iOS simulator: a push in front, behind, and one whose tap starts the app. |
| Performance | One iPhone: `docs/project/performance.md`. The Bench workflow writes what 300 rows cost to build, next to published versions, on every change to the framework. |
| Built by agents from the guide | Runs written up in `docs/agent-runs`. |
| The two stacks compared | `examples/compare`, with what the numbers do and do not show. |

## Not verified

The list to go through on devices before 0.7 is at the end of
`docs/project/known-gaps.md`. Beside it:

* On real phones: Triage, Todo and the Showroom; how a swipe and the
  animations feel; release builds.
* VoiceOver and TalkBack. On the simulator, presses made through
  accessibility inside an open sheet once landed on its barrier; raw taps
  worked. Not looked at since.
* Firefox and Safari, for the web pages: CI uses Chrome.
* An iPad and an Android tablet.
* Push through OneSignal at all; Firebase push on iOS; a device token
  from Apple (the simulator run had no Push Notifications capability).
* A task on iOS run by the system itself, and one asked for with `soon`.
* One debug run on an Android emulator stopped answering right after a
  task ran while the app was open. Not seen again, there or on a real
  phone. Not explained.
* How a swipe and the animations feel under a finger.
* Performance beyond one iPhone: an Android phone, an older phone.
* The built-in words in French, German, Portuguese and Italian, by
  someone who speaks them; Spanish on a device.
* The star icon shows as a box in pictures drawn by tests: the test font
  lacks the character.

## Known gaps

`docs/project/known-gaps.md` is the list, and the page users read.

## Next

`docs/project/roadmap.md` is the plan. In short: close the known gaps in
0.6.x patch releases; go through the device list and make the breaking
changes in 0.7; then proof from people outside the project before 1.0.

## How to run

```sh
fvm flutter pub get                  # once, at the repository root
fvm dart run melos run analyze
fvm dart run melos run test
fvm dart run melos run check
```

Run an example with Flutter directly, so its keys work:

```sh
cd examples/todo && fvm flutter run
cd examples/triage && fvm flutter run -t lib/main_sample.dart   # sample data, no account
```

## Working notes

* Work happens on branches and pull requests; `main` is protected.
* Each pull request adds its changelog lines as a file in
  `packages/<package>/changes/`; `tool/gather_changes.py` gathers them at
  release.
* Run `dart format packages` before committing; CI checks it.
* Flutter's contribution policy requires that a person understands and
  can discuss any code sent upstream. That applies if parts of Featherline
  are ever proposed to Flutter.
