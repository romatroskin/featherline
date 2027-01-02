<div align="center">

<img src="site/brand/featherline-mark.svg" alt="" width="88">

# Featherline

**Flutter apps with a fraction of the code.**<br>
One way to do each thing, written so a person or an AI agent can build an app
end to end, and a tool that says what is wrong.

[![CI](https://github.com/romatroskin/featherline/actions/workflows/ci.yml/badge.svg)](https://github.com/romatroskin/featherline/actions/workflows/ci.yml)
[![pub package](https://img.shields.io/pub/v/featherline.svg?label=featherline)](https://pub.dev/packages/featherline)
[![docs](https://img.shields.io/badge/docs-featherline.puffpuff.dev-2f4de0)](https://featherline.puffpuff.dev)
[![Flutter](https://img.shields.io/badge/Flutter-3.47%2B-02569B?logo=flutter)](https://flutter.dev)
[![licence](https://img.shields.io/badge/licence-BSD--3--Clause-blue)](LICENSE)

[Start](https://featherline.puffpuff.dev/start/) ·
[Tutorial](https://featherline.puffpuff.dev/tutorial/) ·
[Docs](https://featherline.puffpuff.dev) ·
[Agent guide](packages/featherline/AGENTS.md) ·
[Moving an app](MIGRATING.md)

</div>

```dart
import 'package:featherline/featherline.dart';

final todos = session.paged(fetchTodos, cache: 'todos', shape: todoShape);

final home = screen('/', homeView, requires: signedIn, examples: [
  example('loaded', [todos.withData(sampleTodos)]),
  example('empty', [todos.withData([])]),
  example('failed', [todos.failing()]),
]);

Widget homeView() => Page(title: texts().todos, [
  todos.list((todo) => Tile(todo.title, onTap: detail.go(todo.id))),
]);
```

Those lines are a list that loads page by page, refreshes on a pull,
shows its loading, empty and failed states, is kept on the device for
the next start, is fetched only while someone is signed in, and is
forgotten at sign-out.

<div align="center">
<picture><source media="(prefers-color-scheme: dark)" srcset="site/public/gallery/triage-inbox-dark.webp"><img src="site/public/gallery/triage-inbox.webp" alt="The inbox of the example GitHub client" width="200"></picture>
<picture><source media="(prefers-color-scheme: dark)" srcset="site/public/gallery/triage-issue-dark.webp"><img src="site/public/gallery/triage-issue.webp" alt="An issue written in Markdown" width="200"></picture>
<picture><source media="(prefers-color-scheme: dark)" srcset="site/public/gallery/showroom-labels-dark.webp"><img src="site/public/gallery/showroom-labels.webp" alt="Badges, avatars and callouts" width="200"></picture>
<picture><source media="(prefers-color-scheme: dark)" srcset="site/public/gallery/showroom-drawing-dark.webp"><img src="site/public/gallery/showroom-drawing.webp" alt="Progress rings and a drawing" width="200"></picture>
<br>
<sub>The example apps, drawn from their screens' examples by one line of test code. Light or dark, as your GitHub theme is.</sub>
</div>

## One source: a phone app, a desktop app and a website

<div align="center">
<a href="https://featherline.puffpuff.dev/kites/"><picture><source media="(prefers-color-scheme: dark)" srcset="site/public/gallery/kites-web-dark.webp"><img src="site/public/gallery/kites-web.webp" alt="The Kites shop as a website: a headline, a drawn kite, three promises and the kites with their prices" width="640"></picture></a>
<picture><source media="(prefers-color-scheme: dark)" srcset="site/public/gallery/kites-web-phone-dark.webp"><img src="site/public/gallery/kites-web-phone.webp" alt="The same page on a phone" width="180"></picture>
<br>
<sub><a href="https://featherline.puffpuff.dev/kites/">featherline.puffpuff.dev/kites</a>: the Kites shop, written out as web pages. Nothing is behind it but the pages.</sub>
<br><br>
<picture><source media="(prefers-color-scheme: dark)" srcset="site/public/gallery/kites-app-front-dark.webp"><img src="site/public/gallery/kites-app-front.webp" alt="The shop's front page in the Android app" width="180"></picture>
<picture><source media="(prefers-color-scheme: dark)" srcset="site/public/gallery/kites-app-cart-dark.webp"><img src="site/public/gallery/kites-app-cart.webp" alt="The cart in the Android app: two kites and the total" width="180"></picture>
<picture><source media="(prefers-color-scheme: dark)" srcset="site/public/gallery/kites-app-order-dark.webp"><img src="site/public/gallery/kites-app-order.webp" alt="An order placed in the Android app" width="180"></picture>
<picture><source media="(prefers-color-scheme: dark)" srcset="site/public/gallery/kites-app-mac-dark.webp"><img src="site/public/gallery/kites-app-mac.webp" alt="The same front page in the macOS app, with its tabs down the side" width="400"></picture>
<br>
<sub>The same shop as an app: on an Android phone, and in a macOS window, where the tabs move to the side.</sub>
</div>

[`featherline_html`](packages/featherline_html) writes an app's screens
out as plain HTML pages: each page whole for a search engine, live in the
browser once its script loads, and moving from page to page without a
load. The screens, the state and the components are the app's own: every
picture above is [one source](examples/kites), a shop with a cart that is
kept, a checkout behind a sign-in, and orders. It has been run on an
iPhone, an Android phone, macOS and in a browser; on a wide window the
tabs move to the side and an order opens beside the list. The web side is
a preview: [what has a page and what has not](docs/project/web-pages.md).

## Why

Featherline sits on Flutter's `widgets` layer and replaces what apps
usually stack on top of it: a state library, a router, an HTTP client,
a storage wrapper and a component kit. Because those parts were made
together, they fit.

- **Three things to learn.** `state` is a value the screen follows.
  `resource` is data from elsewhere, with loading, failure and retry.
  `screen` is a place with a path and examples. The rest builds on them.
- **One way to do each thing.** Where state is declared decides how long
  it lives. A write the user makes is queued and works offline. A type
  crosses the wire through one shape.
- **A tool that says what is wrong.** Every screen has examples. The
  check draws each at two sizes and in two themes, walks through its
  steps, and reports overflow, contrast, tap targets and missing labels
  as one line of JSON.
- **Components, and the parts to build your own.** The usual ones are
  there, from buttons and fields to menus, swipe actions and a progress
  ring, and a list put in order by hand. Each is made from a few public parts: `Pressable` for touch,
  `Anchored` to float a panel, `Animated` for motion, `Pull` for dragging
  and `Draw` for a canvas in the theme's colours.
- **Any design, without leaving Featherline.** A `Style` takes exact
  measures, any corner, gradients, frosted glass, shadows and a tilt or
  scale for each state. `Layers` stacks things, `TextLook` names your text
  styles, and `Motion` moves them. A component built on
  them follows the theme and dark mode, and the check judges it in every
  state.
- **Written for agents too.** One guide, short enough to read whole,
  and commands that print an app's structure and where its code breaks
  the rules. Quill lets an agent look at the running app, press what is
  on screen and read its state, so it can try what it built without a
  person watching.

## The same feature, both ways

One feature (sign in, a list that pages and filters, a detail screen, an
offline cache, sign out) built twice against the same tests:

| | Featherline | Riverpod, dio, go_router, Material |
|---|---|---|
| App code | **111 lines** in 3 files | 606 lines in 9 files |
| Packages | **1** | 6 |

[`examples/compare`](examples/compare) holds both, and says what the
numbers do and do not show.

## Built by agents, from the guide

| Task | Time | Result |
|---|---|---|
| [Add starring to a GitHub client](docs/agent-runs/star.md) | 4 min 7 s | merged with no hand edits |
| [Move an app from Riverpod, dio and go_router](docs/agent-runs/migrate.md) | 3 min 35 s | tests and check passed on the first run |
| [Add search to a screen and try it in the running app](docs/agent-runs/quill.md) | 18 min 50 s | all five points shown through Quill, with nobody watching |

Each was a fresh agent with the guide and no other knowledge of the
project. The write-ups include what went wrong.

## Start

```sh
flutter pub add featherline
flutter pub add dev:featherline_check
```

Then follow [Start](https://featherline.puffpuff.dev/start/), or give an
agent [`AGENTS.md`](packages/featherline/AGENTS.md).

## What is in the repository

| | |
|---|---|
| [`packages/featherline`](packages/featherline) | The framework: state, resources, screens, forms, the server client, saved state, components. |
| [`packages/featherline_check`](packages/featherline_check) | The check, plus Quill (the inspector for a running app), Preen (the theme designer) and commands for pictures of every screen, a map of an app, the rules, platform files and sizing a migration. |
| [`packages/featherline_notifications`](packages/featherline_notifications) | Local notifications on the device. |
| [`packages/featherline_background`](packages/featherline_background) | Work that goes on when the app is not in front: a call gets time to finish, tasks run later. |
| [`packages/featherline_push_firebase`](packages/featherline_push_firebase) | Push notifications through Firebase. |
| [`packages/featherline_push_onesignal`](packages/featherline_push_onesignal) | Push notifications through OneSignal. |
| [`packages/featherline_push_apple`](packages/featherline_push_apple) | Push notifications straight from Apple, iOS only. |
| [`packages/featherline_plume`](packages/featherline_plume) | Plume, the gallery: every screen and example at any size, theme and text size. |
| [`packages/featherline_html`](packages/featherline_html) | A preview: writes an app out as plain HTML pages, live in the browser, from the same code. |
| [`examples/kites`](examples/kites) | A shop that is an app and a website from one source. [See the website](https://featherline.puffpuff.dev/kites/). |
| [`examples/triage`](examples/triage) | A GitHub client: inbox, repositories, issues, comments, offline writes. |
| [`examples/todo`](examples/todo) | A todo app that uses the device: saved state, secrets, permissions, notifications. |
| [`examples/showroom`](examples/showroom) | One screen for each kind of component, to look at on a device. |
| [`examples/compare`](examples/compare) | One feature built with Featherline, with the usual stack, and moved from one to the other by an agent. |
| [`docs`](docs) | The manual, one file per page. [`site`](site) builds the website from it. |

## Status

Version 0.6, not yet stable: the API can still change, and what is
planned on the way to 1.0 is in [the roadmap](docs/project/roadmap.md).
Every component has been looked at on the iOS simulator, in light and
dark; the Kites example on a real iPhone and a real Android phone, on a
foldable emulator and as a macOS app too. Read
[the known gaps](docs/project/known-gaps.md) and
[what is verified](STATUS.md) before relying on it.

## Working in the repository

Packages share one dependency resolution through
[pub workspaces](https://dart.dev/tools/pub/workspaces);
[Melos](https://melos.invertase.dev) runs tasks across them. Flutter
3.50.4 is pinned in `.fvmrc`.

```sh
flutter pub get                 # once, at the repository root
dart run melos run analyze      # analyze every package
dart run melos run test         # run every package's tests
dart run melos run check        # run the check on the example app
```

Run an example with Flutter directly, so its keys work (`r` to hot
reload, `R` to restart, `q` to quit):

```sh
cd examples/todo
flutter run                     # or: flutter run -t lib/plume.dart for the gallery
```

[`CONTRIBUTING.md`](CONTRIBUTING.md) says what a change needs, and
[`DESIGN.md`](DESIGN.md) why the API looks the way it does. Commit
messages follow [Conventional Commits](https://www.conventionalcommits.org).

## Licence

BSD 3-Clause, the licence Flutter uses. See [LICENSE](LICENSE). Copyright
belongs to the people listed in [AUTHORS](AUTHORS).

<div align="center">
<sub>By <a href="https://puffpuff.dev">PuffPuff</a>.</sub>
</div>
