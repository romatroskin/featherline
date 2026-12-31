# Working on Featherline

Featherline is a framework on top of Flutter's `widgets` layer, by PuffPuff
(`puffpuff.dev`). No Material, no Cupertino. Goals: less code, apps an AI
can build end to end, any design built from Featherline's own primitives.
This file is for an agent (or a person) picking the work up.

## How work is done

* **Branches and pull requests.** Never push to `main`. The owner merges.
* **Each PR starts from `main`.** No stacking. Before adding a commit to a
  branch, check its PR is not already merged
  (`gh api repos/romatroskin/kite/pulls/<n> --jq .merged`).
* **Fewer, larger PRs** are preferred over many small ones.
* **A change note per PR** in `packages/<pkg>/changes/<name>.md`. They are
  gathered at release by `python3 tool/gather_changes.py`.
* **`dart format` before every commit.** CI fails on analyzer warnings and
  infos. `packages/featherline_html` and `examples/kites` use page width
  120. Do not run plain `dart format` on `examples/triage` or
  `examples/compare`.
* **Say what was checked and what was not** in every PR and report.
* Use Flutter through `fvm` (`fvm flutter ...`).

## Releases

1. Bump `version:` and add the changelog heading; run
   `python3 tool/gather_changes.py`; open a release PR.
2. A simulator pass comes **before** the release PR is merged.
3. The owner merges, **then** pushes the tag `<package>-v<version>`,
   **one tag per `git push`**. A tag pushed before the merge fails the
   publish workflow and has to be deleted and made again.
4. `featherline` first when another package needs its new version.
5. In 0.x: additive changes go in a patch release; breaking ones wait for
   the next minor. A package's first version is published by hand.

## Things an agent must not do

* Never type, read or print the owner's GitHub token or any other secret.
  Not into a field, not from the clipboard, not into a log.
* Do not comment, star or otherwise write on the owner's real GitHub
  repositories from an app under test (the Triage example signs in to his
  account: look, never write).
* Tags, repository settings, pub.dev, Cloudflare, Firebase, Apple and
  OneSignal accounts are the owner's to change.
* Quill must never print secrets.
* No `featherline_core` split, no dependency on Jaspr.
* Not another expenses tracker as an example.

## The design rule

Test every design against hot reload, state across reload, rebuild
boundaries, `const`, keys, disposal and the inspector.

## Where things are

| Path | What |
|---|---|
| `packages/featherline` | the framework. `lib/src/core` is pure Dart (a test keeps Flutter out of it) |
| `packages/featherline/lib/src/composed` | components built only from primitives: one source for app and web |
| `packages/featherline_html` | writes an app out as web pages (preview, unpublished, name not settled) |
| `packages/featherline_check` | the check tool and Quill (inspector) |
| `packages/featherline_plume` | Plume (gallery); Preen is the theme designer |
| `examples/showroom`, `triage`, `todo`, `kites`, `compare` | example apps; `kites` is also a website |
| `docs/` | the manual; the site is built from it on every merge |
| `packages/featherline/AGENTS.md` | the guide for agents **building apps with** Featherline |

## The direction now (toward 0.6)

1. **Everything built from primitives.** See `docs/project/primitives.md`.
   A component in `lib/src/composed` is a `Component`, imports only
   `package:featherline/featherline.dart`, and keeps its name, arguments
   and tests. When one needs something the primitives cannot say, the
   primitive gains it, on both sides. Done (once #178 is merged): `Badge`,
   `Avatar`, `Spinner`, `Progress`, `Skeleton`, `Callout`, `Button`,
   `Check`, `Switch`. Not yet, with what each still needs from the
   primitives: `Tile` (a look drawn wider than its content), `Message` (a
   part that fills the room left and scrolls), `Ring` (a child shrunk to
   fit), `Accordion` (a component's own state on the web), `Stepper` (a
   value a screen reader can raise and lower), then `Tabs`, `Menu`,
   `Tooltip`, the pickers, `DataTable`.
2. **`featherline_html`** is the headliner of 0.6. Each primitive has an
   HTML twin in `lib/src/`; `tool/in_step.dart` keeps their arguments in
   step. `examples/kites/tool/browser_check.dart` uses the written site in
   a real browser, in CI.
3. Still to do for 0.6 on the web: twins for `Icon`, `Scroll` and the
   floating layer under menus and tooltips; `confirm`, `alert`, `sheet`,
   `toast`; a component's `keep` and `tokens`; a page's description, share
   picture, sitemap and fonts. Then a web section in the manual, new
   screenshots, a simulator pass on iOS and Android, and the release.
4. Known gaps are listed in `docs/project/known-gaps.md`.

## Checking work

```sh
dart run melos run test            # every package's tests
dart run melos run check           # the example app's check
cd examples/kites                  # the website
dart run featherline_html:site tool/site.dart build/site
dart run featherline_html:site --js web/main.dart build/site/app.js
dart run tool/browser_check.dart build/site
cd packages/featherline_html && dart run tool/in_step.dart
```

For anything a person will see, look at it: run the Showroom
(`cd examples/showroom && fvm flutter run`) and drive it with Quill, in
light and dark.
