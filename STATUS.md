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
| Framework tests: core, forms, paging, journal, input, guards, paged list | 55 of 55 passing. Includes tapping an input to open the keyboard, a guard revealing and hiding a screen, and a list loading page two and refreshing on pull. |
| Example app: interaction tests and check tool | 54 of 54 passing. Check report `{"ok":true,"screens":3,"cases":48,"problems":[]}`. |
| Walk-through steps | The three walk-throughs in the example (search, open a todo and go back, save an empty form then fix it) pass inside the 48 cases. |
| Workspace and Melos | `pub get` at the root resolves; `melos run test` and `melos run check` complete and write their reports. `melos run analyze` has not been reported. |
| Plume on the iOS simulator | Opened with `melos run plume` and operated remotely: switching examples across screens, light and dark, text x2, the Fill and Tablet sizes, navigation inside the frame, toggling a checkbox, Reset undoing it, the failed and invalid-form states, and the Screens list all behaved correctly. Typing was not tried. |
| Plume and preview tests | `plume_test.dart` and `preview_test.dart` passing under `melos run test` (57 framework tests, 2 Plume). |
| Whole repository type-checks | Zero analyzer issues against the Flutter 3.50.4 sources. |

## What is not verified

* **Plume fixes after the first look on a device.** The gallery's controls
  were missing from the accessibility tree while a screen was previewed
  (the previewed route hid everything drawn before it); the preview now has
  its own place in that tree. On a phone the preview now fills its space by
  default and the controls sit in one scrolling row. These changes and the
  new narrow-window test type-check and have not been run.
* **Duplicate accessibility entries.** In the simulator's accessibility
  listing, each control of a previewed screen appeared twice. Whether that
  is the listing tool, the nested app widget, or the components has not been
  established.
* **Wide screens.** At tablet width, inputs and buttons stretch across the
  whole screen. Content needs a maximum width; that belongs to layer 3.
* **Pull-to-refresh on a device.** Passing in a widget test; the feel of the
  gesture on a real phone has not been tried.
* **Deep links and dark mode switching.** No test, not confirmed on a device.
* **Android.** Only the iOS simulator has been used.
* **Keyboard inset.** `Page` pads its bottom by the keyboard height; not
  confirmed on a device.

## Known gaps

* `Input` has no selection handles. Copy and paste use the system menu on
  iOS only.
* No localisation, offline
  storage or permissions.
* Form fields are text and boolean. No pickers or multi-line input.
* A resource lives as long as the app.
* Screens take zero or one argument.
* Built-in strings ("Back", "Try again", "Loading") are English.

## Next

1. Run `pub get` at the root and the Melos scripts; fix what the
   restructure turns up.
2. Run the Plume test and open the gallery (`melos run plume`); fix what it
   turns up.
3. Layer 3: localisation, responsive layout, animation defaults.
4. Continuous integration that runs the Melos scripts on every pull request.
5. Before going public: choose a licence, register the `puffpuff.dev`
   publisher on pub.dev, publish a first version to claim the name.

## How to run

```sh
fvm flutter pub get                  # once, at the repository root
fvm dart run melos run analyze
fvm dart run melos run test          # writes build/test_report.json per package
fvm dart run melos run check         # writes examples/todo/build/featherline_check.json
fvm dart run melos run plume         # opens the example app in the gallery
```

Or without Melos:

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
