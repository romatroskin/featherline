# Kite status

Last updated: 2026-12-25. Layer 1 confirmed. Layer 2 in progress: forms and guards confirmed, paging written.

Keep this file current. It is the handover note for whoever, person or
agent, picks the project up next.

## Where things are

* Repo: `romatroskin/kite` on GitHub (private).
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
| Every layer 1 example state renders | `flutter test` in `example/`: 28 cases and the token check, report `{"ok":true,"screens":2,"cases":28,"problems":[]}`, read from `example/build/kite_check.json`. |
| `Input` focuses on tap and stays in step with state | `test/input_test.dart`, reported passing. The owner reports the keyboard opening on tap in the iOS simulator. |
| App interactions: search, toggle, open, back | `example/test/app_test.dart` first test, passing in `example/build/test_report.json`. |
| Root tests: core, forms, input, guards | `flutter test` in the repo root on Flutter 3.50.4, 39 of 39 passing in `build/test_report.json`, including `test/guard_test.dart` and `test/input_test.dart`. |
| Paging logic | 10 tests in `test/core_test.dart`, passing on Dart 3.14.5 with a stand-in runner. Not yet run under `flutter test`. |
| Forms on screen | `example/` on Flutter 3.50.4: check tool `{"ok":true,"screens":3,"cases":40,"problems":[]}` and the "add a todo through the form" test, 46 of 46 passing in `example/build/test_report.json`. |
| Whole package type-checks | Zero analyzer issues against the Flutter 3.50.4 sources. |

## What is not verified

* **Paged lists on screen.** `feed.list`, loading more near the end and
  pull-to-refresh type-check; `test/paged_list_test.dart` has not been run.
  The pull gesture in particular depends on scroll physics and may need
  tuning on a device.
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
* The check tool renders states; it does not tap through them.

## Next

1. Run the root tests and confirm `test/paged_list_test.dart`; try the pull
   gesture on a device.
2. Last piece of layer 2: tap-through steps declared in screen examples.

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
  discuss any code sent upstream. That applies if parts of Kite are ever
  proposed to Flutter.
