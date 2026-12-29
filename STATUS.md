# Featherline status

Last updated: 2026-12-28.

The handover note for whoever, person or agent, picks the project up
next. Keep it current: when something here is confirmed or disproved,
move it between the sections below, with the evidence.

## Where things are

* Repository: `romatroskin/featherline` on GitHub, public. It was created
  as `romatroskin/kite`, and the owner's local folder is still named `kite`.
* Website: `https://featherline.puffpuff.dev`, built from `docs/` by
  `site/` and served by Cloudflare.
* Published on pub.dev under the verified publisher `puffpuff.dev`:
  `featherline`, `featherline_check`, `featherline_notifications` and
  `featherline_plume`. Each package's `CHANGELOG.md` has its versions.
* A release is a version bump merged to `main` and a tag
  `<package>-v<version>` pushed by the owner; `.github/workflows/publish.yml`
  publishes it. `CONTRIBUTING.md` has the steps.
* Developed against Flutter 3.50.4 and Dart 3.14.5, pinned in `.fvmrc`.

## What is built

* **The framework** (`packages/featherline`): state, computed values and
  effects; resources, lists that load page by page and one resource per
  key; forms; saved state and secrets; the signed-in scope; the server
  client with a stand-in, cancelling and uploads; queued writes that work
  offline; permissions; screens, guards, tabs, dialogs, sheets, drawer and
  toast; the components listed in `docs/components`; tokens and styles;
  languages and formatting.
* **The tools** (`packages/featherline_check`): the check over every
  example of every screen, pictures of them, the rules, a map of an app,
  the doctor for platform files, the survey for a migration, and Quill,
  which reads and changes an app while it runs.
* **Plume** (`packages/featherline_plume`), the gallery, and
  **notifications** (`packages/featherline_notifications`).
* **Push**: `push` is in the framework, with a stand-in for tests. Three
  carriers deliver it, each its own package: `featherline_push_apple`
  (seen working on the iOS simulator: a push in front, behind, and one
  whose tap starts the app; the device token not yet seen),
  `featherline_push_firebase` (seen working on an Android emulator with a
  real Firebase project: token, a push in front and behind, a tap that
  opens its screen; iOS and macOS not yet seen) and
  `featherline_push_onesignal` (tests only; held back from pub.dev until
  a real push is seen through it).
* **Examples**: Triage (a GitHub client), Todo (the device), Showroom (one
  screen per kind of component), and Compare (one feature three ways).

## What is verified, and how

| What | Evidence |
|---|---|
| Tests | Continuous integration runs analysis, every package's tests and the check on each pull request, on Linux. It has passed on every merged pull request. |
| Publishing | Every release since 0.2 was published by tag through the workflow, the last being `featherline` 0.5.0 with five packages beside it. A package's first version is published by hand. |
| On the iOS simulator, seen by operating it | Todo: date chooser, select, pager, back, time wheels. Triage: inbox, pull to refresh. Showroom: every screen in dark, and the newer half in light, on an iPhone 18 Pro: text and buttons, rows, lists, fields, choosing, layout, pictures, menus and a panel, accordion, progress, skeleton, badges, avatars, callouts, swipe (both sides, one row open at a time, delete), rings and a drawing, chips, slider, stepper, dates, table, drawer, toast, segments, a Markdown link. |
| Found by looking, not by any check | Labels missing beside checks and switches, a selected row's highlight cramped and then cut off, a chip's words off-centre, a chip that did not look chosen, a callout's button that read as text, a focus ring on a menu opened by a tap. All fixed in 0.5.0. |
| Push | Apple's own service: on the iOS simulator, a push in front, behind, and one whose tap starts the app. Firebase: on an Android emulator with a real project, the token, a push in front and behind, and a tap that opens its screen. |
| On the iOS simulator, reported by the owner | Selecting and copying Markdown text; dark mode; pasting into a field; a tooltip on a long press. |
| Quill against a real app | On the simulator: `state`, `see`, `tap`, `set`, `picture` and `panel` against Showroom and Triage, the pictures looked at. The tab inside Flutter DevTools: state listed, the screen pictured, a button pressed. An agent used it to build and try a feature with nobody watching. |
| Built by agents from the guide | Runs written up in `docs/agent-runs`. |
| The two stacks compared | `examples/compare`, with what the numbers do and do not show. |

## Not verified

* A real phone, of either kind.
* VoiceOver and TalkBack. On the simulator, presses made through
  accessibility inside an open sheet once landed on its barrier; raw taps
  worked. Not looked at since.
* Android since the first versions, apart from Firebase push: the newer
  components, notifications and the camera permission in Todo.
* Push through OneSignal at all; Firebase push on iOS; a device token
  from Apple (the simulator run had no Push Notifications capability).
* The open `Menu` with a screen reader: pointed at by position through
  the simulator's accessibility, an item reported the text under the
  menu. Pressing items by name worked.
* How a swipe and the animations feel under a finger.
* Performance. Nothing has been measured.
* Spanish on a device.
* The text field's iOS menu error ("Attempted to show while another
  instance was still visible"): fixed by keeping one menu per field, and
  not seen again by the owner, but never reproduced in a test.
* Quill's panel opened by two fingers on a real phone; on the simulator it
  was opened by the command.
* The star icon shows as a box in pictures drawn by tests: the test font
  lacks the character.

## Known gaps

`docs/project/known-gaps.md` is the list, and the page users read.

## Next

1. Push: see the Firebase carrier on iOS; see a real push through the
   OneSignal carrier and publish it; then the web through Firebase, and
   macOS for the Apple carrier. Background work is not started.
2. Pictures for the docs and the READMEs, in light and dark, with the new
   components. The tests already draw them on CI (`pictureScreens` for
   Triage, Todo and the Showroom); they have to be fetched and put in
   `site/public/gallery`.
3. Performance, measured on the Compare example on a device: app size,
   startup, rebuilds, frame times, memory. Nothing has been measured.
4. Checks that need a person and a device: VoiceOver on the open `Menu`,
   how a swipe and the animations feel, Android, a real phone.
5. Success and warning colours in the theme, with tones for `Badge` and
   `Callout`; a Showroom screen for `Scroll` and the tab bar.
6. Smaller gaps: Markdown code highlighting, the text magnifier, uploads
   of large files, a filtered list that loads on.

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
