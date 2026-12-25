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
| Languages | `packages/featherline/lib/src/core/locale.dart`, `packages/featherline/lib/src/ui/strings.dart` |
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
| Framework tests: core, forms, paging, journal, input, guards, paged list, preview, layout, semantics | 64 of 64 passing. Includes tapping an input to open the keyboard, a guard revealing and hiding a screen, and a list loading page two and refreshing on pull. |
| Example app: interaction tests and check tool | 54 of 54 passing. Check report `{"ok":true,"screens":3,"cases":48,"problems":[]}`. |
| Walk-through steps | The three walk-throughs in the example (search, open a todo and go back, save an empty form then fix it) pass inside the 48 cases. |
| Workspace and Melos | `pub get` at the root resolves; `melos run test` and `melos run check` complete and write their reports. `melos run analyze` has not been reported. |
| Plume on the iOS simulator | Opened with `melos run plume` and operated remotely: switching examples across screens, light and dark, text x2, the Fill and Tablet sizes, navigation inside the frame, toggling a checkbox, Reset undoing it, the failed and invalid-form states, and the Screens list all behaved correctly. Typing was not tried. |
| Plume and preview tests | `plume_test.dart` (wide and phone-width) and `preview_test.dart` passing under `melos run test`: 57 framework tests, 3 Plume. |
| Plume fixes on the iOS simulator | After the fix, the gallery's own buttons appear in the accessibility listing while a screen is previewed; on the phone the preview fills its space under one scrolling row of controls. Seen by operating the simulator remotely. |
| Content width | `test/layout_test.dart` passing: content is at most 640 wide and centred at 1200, full width on a phone, and `fullWidth` opts out. Not yet looked at on a device. |
| One accessibility node per control | `test/semantics_test.dart` passing, in an app and in a preview. The duplicate entries seen in the simulator therefore come from how the simulator window lists elements, not from Featherline. |
| Whole repository type-checks | Zero analyzer issues against the Flutter 3.50.4 sources. |

## What is not verified

* **Languages (layer 3, first piece).** `localized`, `setLocale`, built-in
  component and rule texts in English and Spanish, right-to-left layout,
  the check tool's `locales` option, Plume's language control, and the
  example app translated into Spanish. The language logic has 6 tests
  passing on Dart 3.14.5 with a stand-in runner. Everything on screen,
  `test/language_test.dart`, and the example's check in two languages
  (expected: 96 cases) type-check and have not been run. Spanish texts are
  longer, so overflow in the check report is a real possibility.
* **Pull-to-refresh on a device.** Passing in a widget test; the feel of the
  gesture on a real phone has not been tried.
* **Deep links and dark mode switching.** No test, not confirmed on a device.
* **Android.** Only the iOS simulator has been used.
* **Keyboard inset.** `Page` pads its bottom by the keyboard height; not
  confirmed on a device.

## Known gaps

* `Input` has no selection handles. Copy and paste use the system menu on
  iOS only.
* No offline
  storage or permissions.
* Form fields are text and boolean. No pickers or multi-line input.
* A resource lives as long as the app.
* Screens take zero or one argument.
* Dates, numbers and currencies are not formatted per language.
* Walk-through steps in the check tool run in one language only.

## Next

1. Run `pub get` at the root and the Melos scripts; fix what the
   restructure turns up.
2. Run the language work; fix what the Spanish check turns up.
3. The rest of layer 3: responsive layout by size class, animation defaults.
4. Continuous integration that runs the Melos scripts on every pull request.
5. Before going public: choose a licence, register the `puffpuff.dev`
   publisher on pub.dev, publish a first version to claim the name.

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
