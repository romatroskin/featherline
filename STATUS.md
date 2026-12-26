# Featherline status

Last updated: 2026-12-25. Layers 1 and 2 built and confirmed, including after the restructure into packages with pub workspaces and Melos. Plume, the gallery, is written but not run.

Keep this file current. It is the handover note for whoever, person or
agent, picks the project up next.

## Where things are

* Repo: `romatroskin/featherline` on GitHub (private). It was created as
  `romatroskin/kite`; GitHub redirects the old address once the repo is
  renamed in its settings. The owner's local folder may still be named
  `kite`.
* Layout: `packages/featherline` (framework), `packages/featherline_check`
  (check tool), `examples/todo` (example app). Pub workspaces link them;
  Melos runs tasks across them.
* Developed against Flutter 3.50.4 and Dart 3.14.5.

## What is built

| Area | Files |
|---|---|
| State, computed, effect, batch, journal | `packages/featherline/lib/src/core/reactive.dart` |
| Resource | `packages/featherline/lib/src/core/resource.dart` |
| Page-by-page lists | `packages/featherline/lib/src/core/paged.dart` |
| Forms and validation | `packages/featherline/lib/src/core/form.dart` |
| Dates, numbers, money | `packages/featherline/lib/src/core/format.dart` |
| Languages | `packages/featherline/lib/src/core/locale.dart`, `packages/featherline/lib/src/ui/strings.dart` |
| Saved state | `packages/featherline/lib/src/core/storage.dart`, `packages/featherline/lib/src/ui/device_store.dart` |
| Permissions | `packages/featherline/lib/src/core/permission.dart`, `packages/featherline/lib/src/ui/device_permissions.dart` |
| Offline: cached resources, queued writes | `packages/featherline/lib/src/core/outbox.dart`, `packages/featherline/lib/src/core/resource.dart` |
| Notifications | `packages/featherline/lib/src/core/notification.dart`, `packages/featherline_notifications/lib/featherline_notifications.dart` |
| Shapes (serialization) | `packages/featherline/lib/src/core/shape.dart` |
| Route matching | `packages/featherline/lib/src/core/route_pattern.dart` |
| Contrast maths | `packages/featherline/lib/src/core/contrast.dart` |
| Tokens and theme | `packages/featherline/lib/src/ui/tokens.dart` |
| Reactive widget | `packages/featherline/lib/src/ui/watch.dart` |
| Screens, guards, steps, navigation, App, Preview | `packages/featherline/lib/src/ui/screen.dart` |
| Components, resource and paged views | `packages/featherline/lib/src/ui/components.dart` |
| Check tool | `packages/featherline_check/lib/featherline_check.dart` |
| Plume, the gallery | `packages/featherline_plume/lib/featherline_plume.dart` |
| Todo example | `examples/todo/lib/main.dart` |

## What is verified, and how

All of the following was run by the repo owner on Flutter 3.50.4 through the
Melos scripts, after the restructure, and read from the JSON reports in the
working folder.

| What | Evidence |
|---|---|
| Framework tests: core, forms, paging, journal, languages, input, guards, paged list, preview, layout, semantics | 72 of 72 passing. Includes tapping an input to open the keyboard, a guard revealing and hiding a screen, and a list loading page two and refreshing on pull. |
| Example app: interaction tests and check tool | 102 of 102 passing. |
| Walk-through steps | The three walk-throughs in the example (search, open a todo and go back, save an empty form then fix it) pass inside the 48 cases. |
| Workspace and Melos | `pub get` at the root resolves; `melos run test` and `melos run check` complete and write their reports. `melos run analyze` has not been reported. |
| Plume on the iOS simulator | Opened with `melos run plume` and operated remotely: switching examples across screens, light and dark, text x2, the Fill and Tablet sizes, navigation inside the frame, toggling a checkbox, Reset undoing it, the failed and invalid-form states, and the Screens list all behaved correctly. Typing was not tried. |
| Plume and preview tests | `plume_test.dart` (wide and phone-width) and `preview_test.dart` passing under `melos run test`: 57 framework tests, 3 Plume. |
| Plume fixes on the iOS simulator | After the fix, the gallery's own buttons appear in the accessibility listing while a screen is previewed; on the phone the preview fills its space under one scrolling row of controls. Seen by operating the simulator remotely. |
| Content width | `test/layout_test.dart` passing: content is at most 640 wide and centred at 1200, full width on a phone, and `fullWidth` opts out. Not yet looked at on a device. |
| One accessibility node per control | `test/semantics_test.dart` passing, in an app and in a preview. The duplicate entries seen in the simulator therefore come from how the simulator window lists elements, not from Featherline. |
| Languages | `test/language_test.dart` passing: app texts, component texts and rule messages change together, and a right-to-left language mirrors the layout. Example check clean in English and Spanish: `{"ok":true,"screens":3,"cases":96,"problems":[]}`. In Plume on the simulator, switching to ES changed a pushed screen in place, including the built-in Back button. |
| Continuous integration | The workflow ran on GitHub (Linux, Flutter 3.50.4) and passed: analyze, test and check. This is the first run of the suites on a machine other than the owner's Mac. |
| Saved state | Core tests passing: restore, save, custom types, unreadable values, clear, failures. `test/storage_test.dart` runs the app over the storage plugin's in-memory stand-in: restore before the first screen, save on change, and the next start sees it. **Not yet run on a device**, where the real plugin stores the values. |
| Secrets | Core tests passing: own store, restore, clear, not saved during previews. `test/storage_test.dart` runs the app over the secure storage plugin's test stand-in. **Not run on a device**: the real keychain has not been exercised, and the example app does not use a secret. |
| Permissions | Core tests passing. `test/permission_test.dart` runs the app over a stand-in for the device's permission system: ask, refuse for good, open settings, return and see the change. **Not run on a device**: no real system question has been shown, and the example app asks for nothing. |
| Offline | `test/offline_test.dart` passing: writes sent at once, kept on failure, sent in order, kept across a restart, refused writes set aside, retry after a wait, nothing queued during previews; cached resources restored, kept through a failed load, and not overwritten while writes wait. `test/offline_app_test.dart` runs it through the app: a write goes out when the app returns to the front and at the next start. **Not tried against a real server or with a real lost connection.** |
| Notifications | `test/notification_test.dart` passing: permission asked once, schedule listed and kept across a restart, replace, cancel, taps. `test/notification_app_test.dart`: a tap opens its screen, also when it starts the app. `featherline_notifications` tests run against a stand-in for the plugin's channel. **No notification has been shown on a device**, and the package cannot be type-checked in the assistant's workspace, only on CI. |
| Shapes | `test/shape_test.dart` passing: every field kind in both directions, defaults for missing fields, lists, maps and nullable values, clear errors naming the field, and use in saved state, a cached resource and a queued write. The example's check tries the todo shape on each sample todo. |
| Components, styles, kept state | `test/custom_component_test.dart`: a `Component` on `Pressable` and `Box` is tappable, at least 48 by 48 and announced; it keeps its own state, rebuilds without its screen, and starts fresh after leaving the tree; state kept by a screen is let go when the screen closes and its effect disposed; styles layer (component, app, instance) and change while pressed; defaults unchanged. Not looked at on a device. |
| More inputs, pictures, icons | `test/more_inputs_test.dart`: `Switch` and `Choose` behaviour and announcements, multi-line and typed `Input`, `Image` placeholder and label, `Icon` label. Not looked at on a device; a real network picture has not been loaded. |
| Hot reload | Measured in the Dart VM: after a reload, methods, named functions and stored tear-offs run new code; a function written inline in a `final`, and one returned by a set-up call, keep the old code. Seen on the simulator before the fix: an edit to an inline screen body did not appear after `r`. Seen on the simulator after the fix: an edit to a named screen function and an edit to the texts function both appeared after `r`, with the open screen and its state kept. |
| Triage on an Android emulator | A debug build on a Pixel 8 emulator (API 36), signed in with a real account. Seen by the assistant: the sign-in screen, the selection menu with Paste over the token field, the inbox loaded from GitHub, the status bar's clock and icons, the profile with its language choice. Gone through by hand by the owner: a repository's closed pull requests, one opened with its markdown, starring and unstarring, the selection menu in the comment field, the system back gesture, signing out and in. Reported as working, with faults in looks only: the text of the comment field touched its top edge, and a screenshot also showed italics around a link left as written and code in a serif face (all three fixed since, not yet seen again on the emulator). The run found three bugs before that, all fixed: the app needs `compileSdk = 37` and the internet permission in the main manifest (set by hand in the example), the selection menu stretched down the screen, and the status bar's marks were white on white. |
| Device features on the iOS simulator | Operated by hand through the example's Device screen on a real build: the app built and installed with every plugin; a todo ticked in an earlier run was still ticked after a rebuild and restart; a secret saved; the real camera question appeared with the app's text and the screen followed the answer; the real notification question appeared; a notification banner showed in the foreground and tapping it opened the todo it pointed at. Not yet tried: the count and secret after a restart, a scheduled notification with the app in the background, the offline section, Android. |
| Tabs, dialogs, sheets, reset | `test/overlay_tabs_test.dart`: `confirm` answers yes, no, and no when dismissed; `alert` waits; a sheet keeps its own state and returns its result; tabs keep each tab's state, build a tab on first visit, switch on `go()` and on a tapped notification, are announced with the chosen one marked, and run down the side when wide. `test/reset_test.dart`: state, saved state, secrets, resources (with cache), paged lists, forms and the outbox. Not looked at on a device. |
| Scope and paged cache | `test/scope_test.dart` passing: nothing fetched while signed out; sign-out resets state, saved state, resources, paged lists and queued writes, on screen and on the device; a different user sees none of the first one's data; a user found signed in at start keeps their cache; what an untouched member saved in an earlier run is also forgotten; a paged list restores its items, keeps them through a failed load, uses its item shape and respects its limit. Pure Dart, run locally and on CI. |
| Triage, the GitHub client | Logic tests (15) pass locally and on CI, including issues and a repository parsed from real responses. The client ran against the live API for a repository's issues over two pages, one issue and its comments. The check passes: 7 screens, 160 cases. Seen in Plume on the iOS simulator with sample data: inbox, issue with pills, labels and real avatars, repositories, a repository with its filter, and the list beside an empty detail at tablet size; opening a notification marked it read and the tab count followed. **Not yet done**: signing in with a real token, so notifications and "my repositories" have never run live. Found on the simulator: pressing a tab through the accessibility interface did nothing (restructured, not yet re-checked), and sample times all read "now" (fixed). |
| One feature built both ways | `examples/compare`: sign-in, a paged list kept for offline, a filter, one item by path and sign-out, built with Featherline (111 lines in 3 files) and with Riverpod, dio, go_router, shared_preferences, secure storage and Material (606 lines in 9 files). Both pass the same behaviour tests and an on-screen test on CI. Written by one author; not timed; see its README for what it does not show. |
| An agent building a feature | One recorded run, in `docs/agent-runs/star.md`: starring a repository, from the guide and a three-sentence brief, in about four minutes with no hand edits; passing on CI after two fixes to the framework's own tools; tried against the real GitHub on the simulator. |
| Markdown | The reader: `test/markdown_test.dart` passing (25 tests: marks inside a line, nesting, links and bare addresses, lists, task lists, quotes, code, tables, odd input), and run over three real pull request texts from this repository. The component: `test/markdown_widget_test.dart` on CI: no overflow at 320 wide or with text twice as large, link taps, a link, a heading and task items in the accessibility tree. Triage shows issue text and comments with it; a link to an issue opens in the app, any other in the browser. |
| The api layer | `test/api_test.dart` passing: typed answers, query and headers, the four kinds of failure, writes, paging by Link header and by a cursor in the body, a resource and a queued write over it, a stand-in swapped in for an example. Run against the live GitHub API from the assistant's workspace: 36 pull requests over three pages, and a missing issue reported as a server error. Triage's client is rewritten on it (165 lines to 58) and its 15 logic tests pass. Not yet run on a device in this form. |
| Whole repository type-checks | Zero analyzer issues against the Flutter 3.50.4 sources. |

## What is not verified

* **Publishing.** The packages are set up to publish, but `dart pub publish
  --dry-run` has not been run, so pub.dev's own checks have not been seen.
* **Pull-to-refresh on a device.** Passing in a widget test; the feel of the
  gesture on a real phone has not been tried.
* **Deep links and dark mode switching.** No test, not confirmed on a device.
* **Saved state on a device.** Tests use the plugin's in-memory stand-in.
  Whether values survive a real restart on iOS has to be tried in the
  simulator: tick a todo, stop the app, start it again.
* **The device screen.** The example has a Device screen with one of each
  device feature. Its logic passes in tests; on a phone it is the way to
  confirm saved state, the keychain, a permission question, a notification
  and a queued write. Its iOS files (Info.plist, AppDelegate) were built and run on the
  simulator; since then the project has moved from CocoaPods to Swift
  packages. Its Android files (Gradle, manifest) were written without
  being built.
* **Android beyond a first run.** Triage has run on an emulator (see
  above). The Todo example, notifications, permissions and the offline
  paths have not been tried there, and no real Android phone has been used.
* **Keyboard inset.** `Page` pads its bottom by the keyboard height; not
  confirmed on a device.

## Known gaps

* `Markdown` does not select or copy text, highlight code by language, or
  read HTML tags, footnotes and `@name` or `#123` references. Opening a
  link is the app's own code (Triage uses `url_launcher`).
* `Input` has no magnifier while dragging a handle or the caret. Its
  handles and menu have not been used on a device yet.
* Saved state is not encrypted and has no versioning: a value saved in a
  shape the app can no longer read falls back to the starting value.
* No push notifications and no background work. Local notifications are
  one-off (nothing repeats) and approximate in time on Android.
* Offline: there is no connectivity sensor, so a failed send is what tells
  the app it is offline, and writes are retried on a timer, at start and on
  return to the front, not the instant the network comes back. A write
  waits until the code declaring its kind has run. Writes are sent again
  if their answer was lost, so servers must tolerate repeats. Nothing
  resolves conflicts between devices. A paged list keeps its first sixty
  items, not its place: after a restart it loads again from the first page.
* Permissions cover eight kinds, and location is while-in-use only. The
  platform declarations (Info.plist, Podfile, Android manifest) are still
  written by hand; `dart run featherline_check:doctor` says which are
  missing and prints the lines.
* Secrets are text only. On iOS they outlive the app being deleted.
* Shapes work with positional constructor arguments only, and a sample
  cannot reveal an optional field the shape leaves out.
* Styles apply to `Box`, `Button`, `Input`, `Tile`, `Check`, `Switch` and
  `Page`. `Choose`, `Select`, `DateInput`, `Pager` and the built-in section
  heading follow the tokens but take no style yet.
* No range of dates, and no date with its time in one field. No icon set
  is included.
* Tabs have one navigation stack for the whole app: a screen opened from a
  tab covers the tabs, and there is no stack per tab.
* Dialogs offer a question and a message; anything richer is a `sheet`.
* Screens take zero or one argument.
* A link to a detail screen opens it on top even on a wide screen; only
  navigation from the list shows it beside. Narrowing a window while a
  detail shows beside the list hides the detail.
* `formatMoney` shows the symbol only; USD and MXN both appear as `$`.
* Formatting loads the month and weekday names of every language, which
  adds to app size.
* Walk-through steps in the check tool run in one language only.

## Next

1. Before going public (see the checklist below).
2. Layer 4 is done for the first release: saved state, secrets,
   permissions, offline and local notifications. Push and background work
   come after going public, push as its own package.
4. Quill, the inspector, and Preen, the token designer.

## Before going public

- [x] Choose a licence: BSD 3-Clause. `LICENSE` is at the root and in each
      package.
- [x] See the CI workflow pass on a pull request.
- [ ] Register `puffpuff.dev` as a verified publisher on pub.dev.
- [x] Remove `publish_to: none` from the three packages.
- [ ] Run `dart pub publish --dry-run` in each package and fix what it
      reports.
- [ ] Publish, in
      order: `featherline`, then `featherline_check` and `featherline_plume`.
      Publishing claims the names; pub.dev gives them to whoever is first.
- [ ] Make the GitHub repository public.
- [ ] Put the docs site up at `featherline.puffpuff.dev`.

## How to run

```sh
fvm flutter pub get                  # once, at the repository root
fvm dart run melos run analyze
fvm dart run melos run test          # writes build/test_report.json per package
fvm dart run melos run check         # writes examples/todo/build/featherline_check.json
```

To open the gallery, run Flutter directly. Started through Melos, `flutter
run` does not receive key presses, so `r`, `R` and `q` do nothing:

```sh
cd examples/todo && fvm flutter run -t lib/plume.dart
```

Or the tests without Melos:

```sh
cd packages/featherline && fvm flutter test --file-reporter json:build/test_report.json
cd examples/todo && fvm flutter test --file-reporter json:build/test_report.json
```

Do not add `examples/todo/test/widget_test.dart` back; `flutter create`
generates it and it tests a counter app that does not exist here.

## Working notes

* Changes should keep `dart analyze` at zero issues.
* Commit messages follow Conventional Commits, so Melos can version the
  packages and write changelogs.
* When a claim in this file is confirmed or disproved, move it between the
  verified and not-verified sections with the evidence.
* Flutter's contribution policy requires that a person understands and can
  discuss any code sent upstream. That applies if parts of Featherline are ever
  proposed to Flutter.
