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
   When `featherline_html` or `examples/kites` changed, run
   `examples/kites/tool/demo.sh` and commit `site/public/kites`: the
   website at featherline.puffpuff.dev/kites is those files.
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
| `packages/featherline_html` | writes an app out as web pages (a preview) |
| `packages/featherline_check` | the check tool and Quill (inspector) |
| `packages/featherline_background` | work when the app is not in front, over the `workmanager` plugin; its iOS side is Swift |
| `packages/featherline_plume` | Plume (gallery); Preen is the theme designer |
| `examples/showroom`, `triage`, `todo`, `kites`, `compare` | example apps; `kites` is also a website, served from `site/public/kites` |
| `docs/` | the manual; the site is built from it on every merge |
| `packages/featherline/AGENTS.md` | the guide for agents **building apps with** Featherline |

## The direction now (0.6 is out)

Additive work ships as 0.6.x patch releases. 0.7 waits for a breaking
change.

1. **Everything built from primitives.** See `docs/project/primitives.md`.
   A component in `lib/src/composed` is a `Component`, imports only
   `package:featherline/featherline.dart`, and keeps its name, arguments
   and tests. When one needs something the primitives cannot say, the
   primitive gains it, on both sides. Done: `Badge`, `Avatar`, `Spinner`,
   `Progress`, `Skeleton`, `Callout`, `Button`, `Check`, `Switch`, `Tile`,
   `Message`, `Ring`, `Stepper`, `Menu`, `Tooltip`. That is all of them:
   what is left is written per side on purpose, because on a page it is
   the browser's own element (`Accordion` is `<details>`, `Select` a
   `<select>`, `DataTable` a `<table>`, the date fields the browser's;
   also `Choose`, `Segments`, `Slider`, `ListOf`, `Pager`, `Swipe`,
   `tabs`). Those twins are in `featherline_html/lib/src/forms.dart`.
2. **`featherline_html`** is the headliner of 0.6. Each primitive has an
   HTML twin in `lib/src/`; `tool/in_step.dart` keeps their arguments in
   step. `examples/kites/tool/browser_check.dart` uses the written site in
   a real browser, in CI.
3. Done on the web for 0.6: `Icon`, `Scroll`, `confirm`, `alert`, `toast`,
   a component's `keep` and `tokens`, and `SiteInfo` (description, share
   picture, canonical address, fonts, sitemap). `sheet` came after. Menus, tooltips, the pickers,
   `DataTable`, `tabs` and `drawer` too, the pickers and the table as the
   browser's own elements. `Pull` and `ListOf(onMove:)` came in 0.6.4, and
   a site moves from page to page without a load. `Motion(follow:)` is the
   browser's own scroll-driven animation (0.1.12). A page's script takes
   what is chosen through `data-set` and what is pressed through `data-tap`.
4. Known gaps are listed in `docs/project/known-gaps.md`.
5. The way to 1.0 is in `docs/project/roadmap.md`; what is and is not
   verified is in `STATUS.md`. Keep both current.

## Checking work

```sh
dart run melos run test            # every package's tests
dart run melos run check           # the example app's check
cd examples/kites                  # the website
dart run featherline_html:site tool/site.dart build/site
dart run featherline_html:site --js web/main.dart build/site/app.js
dart run tool/browser_check.dart build/site
cd packages/featherline_html && dart run tool/in_step.dart
tool/bench.sh                      # what 300 rows cost to build, next to published versions
```

A change to `packages/featherline/lib` also runs the Bench workflow, which
writes that table to its summary. It does not pass or fail on the numbers:
read it before merging. The phone's numbers are in
`docs/project/performance.md`; `tool/measure.sh` takes them.

For anything a person will see, look at it: run the Showroom
(`cd examples/showroom && fvm flutter run`) and drive it with Quill, in
light and dark. What only shows while a finger is down (a row being
carried) is looked at with `carry`, then `picture`, then `let-go`.
