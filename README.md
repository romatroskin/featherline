# Featherline

A small, declarative layer on top of Flutter's `widgets` library, built so
that people and AI agents can write whole apps with little code. By the
PuffPuff studio.

This repository holds the framework, its tools and an example app.

| Path | What it is |
|---|---|
| [`packages/featherline`](packages/featherline) | The framework: state, resources, screens, forms, guards, paged lists, components. Start with its README. |
| [`packages/featherline_check`](packages/featherline_check) | The check tool: renders every example of every screen, walks through its steps, reports problems as JSON. |
| [`packages/featherline_notifications`](packages/featherline_notifications) | Local notifications: connects `notify` to the device. |
| [`packages/featherline_plume`](packages/featherline_plume) | Plume, the gallery: browse every screen and example at any device size, theme and text size. |
| [`examples/todo`](examples/todo) | A todo app built with Featherline. |
| [`site`](site) | The documentation site, built from the Markdown in this repository. |
| [`DESIGN.md`](DESIGN.md) | Why the API looks the way it does. |
| [`STATUS.md`](STATUS.md) | What is built, what has been run and what has not. |

## Compared with the usual stack

[`examples/compare`](examples/compare) builds one feature twice, with
Featherline and with Riverpod, dio, go_router and Material, against the
same tests: 111 lines against 606. Its README says what that does and does
not show.

## Moving an existing app

[`MIGRATING.md`](MIGRATING.md) says how to move an app built with
Riverpod, Bloc, dio, go_router and Material, one feature at a time, logic
first. `dart run featherline_check:survey` sizes the work before you
start.

## For AI agents

[`packages/featherline/AGENTS.md`](packages/featherline/AGENTS.md) is the
guide an agent reads before building with Featherline: the loop, where code
goes, the rules, and a recipe for each common task.
[`examples/triage/AGENTS.md`](examples/triage/AGENTS.md) adds what is
particular to the example app.

## Working in the repository

The packages share one dependency resolution through
[pub workspaces](https://dart.dev/tools/pub/workspaces), and
[Melos](https://melos.invertase.dev) runs tasks across them. Flutter 3.50.4
is pinned in `.fvmrc`.

```sh
flutter pub get                 # once, at the repository root
dart run melos run analyze      # analyze every package
dart run melos run test         # run every package's tests
dart run melos run check        # run the check tool on the example app
```

To open the example app in Plume, the gallery, run Flutter directly so that
its keys work (`r` to hot reload, `R` to restart, `q` to quit):

```sh
cd examples/todo
flutter run -t lib/plume.dart
```

Each test run writes `build/test_report.json` in its package. The check tool
writes `examples/todo/build/featherline_check.json`.

Without Melos, the same from each folder:

```sh
cd packages/featherline && flutter test
cd examples/todo && flutter test
```

See [`CONTRIBUTING.md`](CONTRIBUTING.md) for what a change needs.

Commit messages follow [Conventional Commits](https://www.conventionalcommits.org)
(`feat:`, `fix:`, `docs:`, `refactor:`), which Melos uses to version the
packages and write their changelogs.

## Licence

BSD 3-Clause, the licence Flutter uses. See [LICENSE](LICENSE). Copyright
belongs to the people listed in [AUTHORS](AUTHORS).
