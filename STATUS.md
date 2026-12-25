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
| Reactive core, resource, routes, contrast | 27 tests in `test/core_test.dart`, passing on Dart 3.14.5. Run with a stand-in test runner, not yet confirmed under `flutter test`. |
| Every example state renders | `flutter test` in `example/` on Flutter 3.50.4: 28 cases and the token check passed, report `{"ok":true,"screens":2,"cases":28,"problems":[]}`. Covers exceptions, overflow, tap targets, labels and contrast at phone and tablet size, light and dark. |
| Whole package type-checks | Zero analyzer issues against the Flutter 3.50.4 sources. |

## What is not verified

* **The `Input` fix.** The first version did not focus when the text itself
  was tapped. It now uses `TextSelectionGestureDetectorBuilder`. The change
  type-checks; `test/input_test.dart` covers it but has not been reported as
  run, and the fix has not been confirmed in the simulator.
* **Interaction in general.** Checkbox toggle, opening a todo, Back, deep
  links and dark mode switching have not been confirmed on a device.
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

1. Confirm the `Input` fix and the interactions listed above.
2. Layer 2: forms with validation, pagination and pull-to-refresh, auth
   guards, tap-through tests in the check tool.

## How to run

```sh
fvm flutter test                 # repo root: core and input tests
cd example
fvm flutter test                 # check tool, prints the KITE_CHECK line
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
