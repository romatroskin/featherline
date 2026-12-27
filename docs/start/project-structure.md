# Project structure

Where code goes in a Featherline app. The layout is the same for every
app, so a person or an agent new to one knows where to look.

```
lib/
  main.dart                    the home screen and the list of every screen
  texts.dart                   every text the user reads, per language
  theme.dart                   the app's tokens, if it changes the defaults
  samples.dart                 what screen examples share
  <feature>/<feature>.dart          logic: types, state, functions
  <feature>/<feature>_screens.dart  screens and their examples
  <service>/client.dart        the calls to a server
  <service>/sample_server.dart the stand-in that answers in its place
  session/session.dart         who is signed in
test/
  logic_test.dart     what the app does, tested without drawing
  app_test.dart       the app on screen, from start to finish
  check_test.dart     every example of every screen
  pictures_test.dart  a picture of every example
```

## Logic and screens are separate files

A logic file imports `package:featherline/core.dart` and nothing with
widgets in it. It holds types, state and the functions that change
state. Because nothing in it draws, its tests run in milliseconds and
need no device.

A screens file imports `package:featherline/featherline.dart`. It holds
screens, their examples and the components particular to them. A screen
reads state and calls functions; it does not hold logic of its own.

There is no layer between the two: no view model, no controller, no
repository class. The logic file is the model, and reading state in a
screen is the binding.

## Where a piece of state lives decides how long it lives

| Declared | Lives |
|---|---|
| at the top level: `final x = state(...)` | as long as the app |
| through the session: `session.state(...)`, `session.resource(...)` | while someone is signed in; forgotten at sign-out |
| inside a screen or a component: `keep('name', () => state(...))` | for one visit of that screen |

See [How long state lives](../state/how-long-state-lives.md).

## Two commands that show the structure

```sh
dart run featherline_check:map     # the screens, state and server calls of an app
dart run featherline_check:rules   # where the code leaves this structure
```
