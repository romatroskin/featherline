# Kite status

Last updated: 2026-12-25. Version 0.1.0, layer 1 of 4.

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
| Reactive core, resource, routes, contrast | 27 tests in `test/core_test.dart`. Passing on Dart 3.14.5 with a stand-in runner, and reported passing under `flutter test` on Flutter 3.50.4 by the repo owner. |
| Every example state renders | `flutter test` in `example/` on Flutter 3.50.4: 28 cases and the token check passed, report `{"ok":true,"screens":2,"cases":28,"problems":[]}`. Covers exceptions, overflow, tap targets, labels and contrast at phone and tablet size, light and dark. |
| `Input` focuses on tap and stays in step with state | `test/input_test.dart`, reported passing under `flutter test`. The owner also reports the keyboard opening on tap in the iOS simulator. |
| Whole package type-checks | Zero analyzer issues against the Flutter 3.50.4 sources. |

## What is not verified

* **App interactions.** Search filtering, checkbox toggle, opening a todo
  and Back are covered by `example/test/app_test.dart`, which type-checks
  but has not been run yet. Deep links and dark mode switching have no test
  and have not been confirmed on a device.
* **Android.** Only the iOS simulator has been used.
* **Keyboard inset.** `Page` pads its bottom by the keyboard height; not
  confirmed on a device.

## Known gaps

* `Input` has no selection handles. Copy and paste use the system menu on
  iOS only.
* No pull-to-refresh, pagination, forms, auth guards, localisation, offline
  storage or permissions.
* A resource lives as long as the app.
* Screens take zero or one argument.
* Built-in strings ("Back", "Try again", "Loading") are English.
* The check tool renders states; it does not tap through them.

## Next

1. Run `example/test/app_test.dart` and fix what it finds.
2. Layer 2: forms with validation, pagination and pull-to-refresh, auth
   guards, tap-through tests in the check tool.

## How to run

```sh
fvm flutter test                 # repo root: core and input tests
cd example
fvm flutter test                 # check tool and app interactions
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
