# Featherline status

Last updated: 2026-12-25. Renamed from Kite to Featherline. Layers 1 and 2 built. Everything confirmed except the walk-through steps in the check tool, which are written but not run.

Keep this file current. It is the handover note for whoever, person or
agent, picks the project up next.

## Where things are

* Repo: `romatroskin/featherline` on GitHub (private). It was created as
  `romatroskin/kite`; GitHub redirects the old address once the repo is
  renamed in its settings. The owner's local folder may still be named
  `kite`.
* Package: repo root. Example app: `example/`.
* Developed against Flutter 3.50.4 and Dart 3.14.5.

## What is built

| Area | Files |
|---|---|
| State, computed, effect, batch | `lib/src/core/reactive.dart` |
| Resource | `lib/src/core/resource.dart` |
| Forms and validation | `lib/src/core/form.dart` |
| Page-by-page lists | `lib/src/core/paged.dart` |
| Route matching | `lib/src/core/route_pattern.dart` |
| Contrast maths | `lib/src/core/contrast.dart` |
| Tokens and theme | `lib/src/ui/tokens.dart` |
| Reactive widget | `lib/src/ui/watch.dart` |
| Screens, navigation, App | `lib/src/ui/screen.dart` |
| Components, resource view | `lib/src/ui/components.dart` |
| Check tool | `lib/check.dart` |
| Todo example | `example/lib/main.dart` |

## What is verified, and how

| What | Evidence |
|---|---|
| Reactive core, resource, routes, contrast | 27 tests in `test/core_test.dart`, passing on Dart 3.14.5 and reported passing under `flutter test` on Flutter 3.50.4 by the repo owner. |
| Every layer 1 example state renders | `flutter test` in `example/`: 28 cases and the token check, report `{"ok":true,"screens":2,"cases":28,"problems":[]}`, read from `example/build/featherline_check.json`. |
| `Input` focuses on tap and stays in step with state | `test/input_test.dart`, reported passing. The owner reports the keyboard opening on tap in the iOS simulator. |
| App interactions: search, toggle, open, back | `example/test/app_test.dart` first test, passing in `example/build/test_report.json`. |
| Root tests: core, forms, paging, input, guards, paged list | `flutter test` in the repo root on Flutter 3.50.4, 51 of 51 passing in `build/test_report.json` after the rename, including the test that scrolls to load page two and pulls down to refresh. |
| Example app after the rename | 46 of 46 passing in `example/build/test_report.json`; check report `{"ok":true,"screens":3,"cases":40,"problems":[]}` in `example/build/featherline_check.json`. |
| Forms on screen | `example/` on Flutter 3.50.4: check tool `{"ok":true,"screens":3,"cases":40,"problems":[]}` and the "add a todo through the form" test, 46 of 46 passing in `example/build/test_report.json`. |
| Whole package type-checks | Zero analyzer issues against the Flutter 3.50.4 sources. |

## What is not verified

* **Walk-through steps.** `example(...).then([...])`, the `Preview` host
  with working navigation, and the journal that undoes each case's changes.
  The journal has 4 tests passing on Dart. The check tool running steps,
  and the three walk-throughs in the example app, have not been run.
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

1. Run both suites and confirm the walk-through steps. The check tool should
   report 48 cases across 3 screens.
2. Plume, the gallery tool.
3. Layer 3: localisation, responsive layout, animation defaults.
4. Before going public: choose a licence, register the `puffpuff.dev`
   publisher on pub.dev, publish a first version to claim the name.

## How to run

```sh
fvm flutter test --file-reporter json:build/test_report.json   # repo root
cd example
fvm flutter test --file-reporter json:build/test_report.json   # check tool, app tests
fvm flutter run
```

Do not add `example/test/widget_test.dart` back; `flutter create` generates
it and it tests a counter app that does not exist here.

## Working notes

* Changes should keep `dart analyze` at zero issues.
* When a claim in this file is confirmed or disproved, move it between the
  verified and not-verified sections with the evidence.
* Flutter's contribution policy requires that a person understands and can
  discuss any code sent upstream. That applies if parts of Featherline are ever
  proposed to Flutter.
