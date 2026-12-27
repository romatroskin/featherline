# Featherline

[![pub package](https://img.shields.io/pub/v/featherline.svg)](https://pub.dev/packages/featherline)
[![docs](https://img.shields.io/badge/docs-featherline.puffpuff.dev-2f4de0)](https://featherline.puffpuff.dev)
[![licence](https://img.shields.io/badge/licence-BSD--3--Clause-blue)](https://github.com/romatroskin/featherline/blob/main/packages/featherline/LICENSE)

A small, declarative layer on top of Flutter's `widgets` library. A
person or an AI agent builds a whole app with little code, one way to do
each thing, and a tool that says what is wrong.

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

That list loads page by page, refreshes on a pull, shows its loading,
empty and failed states, is kept on the device for the next start, is
fetched only while someone is signed in and is forgotten at sign-out.

## Three things to learn

| | What it is | |
|---|---|---|
| `state(v)` | a value the screen follows | `final query = state('');` |
| `resource(fn)` | data from elsewhere, with loading, failure, retry and refresh; `paged(fn)` for lists that load page by page | `final todos = resource(fetchTodos);` |
| `screen(path, build)` | a place with a path and examples | `final home = screen('/', homeView);` |

Everything else builds on these: forms, guards, tabs, dialogs, the
signed-in user, saved state and secrets, a server client with a
stand-in, writes that work offline, permissions, notifications,
languages, and components drawn from tokens you set.

## Start

```sh
flutter pub add featherline
flutter pub add dev:featherline_check
```

Needs Flutter 3.47 or later.

* [Start](https://featherline.puffpuff.dev/start/) and a
  [tutorial](https://featherline.puffpuff.dev/tutorial/)
* [The whole API in brief](https://featherline.puffpuff.dev/overview/)
* [For AI agents: the guide](https://github.com/romatroskin/featherline/blob/main/packages/featherline/AGENTS.md), also at
  `https://featherline.puffpuff.dev/agents.md`
* [Moving an app from Riverpod, Bloc, dio and go_router](https://featherline.puffpuff.dev/moving/moving-an-app-to-featherline/)
* [Known gaps](https://featherline.puffpuff.dev/project/known-gaps/)

The manual is in [`docs/`](https://github.com/romatroskin/featherline/tree/main/docs) of the repository, one file per
page, and is what the site is built from.

## A tool that says what is wrong

Every screen has examples: the states a user can see. The
[`featherline_check`](https://pub.dev/packages/featherline_check) package draws each one at
two sizes and in two themes, walks through its steps, and reports
overflow, contrast, tap targets and missing labels:

```
FEATHERLINE_CHECK {"ok":true,"screens":7,"cases":200,"problems":[]}
```

## Status

Version 0.3.0. The API can still change. It has been run on the iOS
simulator and the Android emulator; see
[what is verified](https://github.com/romatroskin/featherline/blob/main/STATUS.md) and the known gaps before relying on
it.

## Licence

BSD 3-Clause. See [LICENSE](https://github.com/romatroskin/featherline/blob/main/packages/featherline/LICENSE).
