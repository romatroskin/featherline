# Featherline design

Why Featherline exists, what it is made of, and the reasoning behind each choice.
Read this before changing the API.

## Name

The framework is **Featherline**, published by the PuffPuff studio
(`puffpuff.dev`). It was first called Kite; that name was already a Flutter
package on pub.dev. Names containing "Dart" or "Flutter" were ruled out to
stay clear of Google's trademarks.

The developer tools:

* **Plume** (`featherline_plume`): a gallery of every
  screen and example, with size, theme and text-scale toggles. Built on the
  same previews the check tool renders. It keeps its own choices in plain
  widget state, because the journal that undoes an example's changes would
  otherwise undo the gallery's settings too.
* **Quill** (in `featherline_check`): an inspector for a running app. It
  reads state, resources and the screen, and presses, types and drags, from
  a command, from a tab in Flutter DevTools or from a panel in the app.
* **Preen** (a page on the site, and a command in `featherline_check`): a token designer that
  edits colours, spacing and radius live, shows contrast failures, and
  exports `Tokens`.

A drag-and-drop visual designer is out of scope until the framework is
stable.

## Goals

1. **Less code.** A screen is mostly declarations. The framework supplies
   loading states, errors, navigation and layout defaults.
2. **Few concepts.** Three primitives and about a dozen components, small
   enough to fit in one prompt.
3. **Apps an AI agent can build end to end.** One way to do each thing, and a
   check tool that reports problems as JSON so an agent can fix and re-run
   without a person looking at a phone.

## What Featherline is not

Featherline is not a replacement for Flutter. It is a Dart layer on top of Flutter's
`widgets` library. Flutter's renderer, text layout, accessibility and
platform embedders stay underneath, so pub plugins keep working and any
Flutter widget can sit next to a Featherline component.

## Decisions

### Build on `widgets`, not Material

Flutter 3.50 deprecated the bundled `material.dart` and `cupertino.dart` in
favour of standalone packages, and describes a style-neutral core as the
direction. Featherline depends only on `widgets`, so it carries no design system it
would later have to remove.

Cost: text selection handles and the Flutter-drawn copy/paste toolbar live in
Material and Cupertino. Featherline's `Input` uses Flutter's own text gesture logic
and the system context menu on iOS, and draws its own handles and
magnifier.

### No code generation

Dart macros were cancelled and augmentations have no confirmed date. Featherline
uses plain functions, primary constructors (Dart 3.13) and dot shorthands
(Dart 3.10). Nothing needs `build_runner`.

This shaped two APIs:

* Navigation is `todoDetail.go(id)`, a method on the screen, because that is
  what makes the argument type-checked without generated code.
* Examples are `example('empty', [todos.withData([])])`, a list of overrides,
  because named arguments per resource would need generation.

### State is a value

`state(v)` returns a cell. Calling it reads and subscribes; `set` and
`update` write. `computed` derives and caches. There is no `StatefulWidget`,
`setState`, `BuildContext` or disposal in app code.

Reads are tracked automatically: whatever runs inside a screen, a `Watch`, a
`computed` or an `effect` subscribes to what it reads and drops what it stops
reading. Equal writes do not notify.

Tracking covers code that runs while the tracked function runs. A list builds
its rows later, as they scroll into view, so `ListOf` tracks each row
separately. A component's own `build` method is not tracked; components get
what they need through the widget tree instead.

### Resources own async

`resource(fetch)` is one primitive for anything asynchronous. It holds
`Loading`, `Ready` or `Failed`, and keeps the last good value during a
refresh or after a failed one.

* The first read starts the fetch.
* State the fetch reads before its first `await` is a dependency. When it
  changes, the resource fetches again and ignores the older answer.
* `reload` calls made during a fetch share that fetch.
* `retries` and `staleAfter` are options, not separate concepts.

### Screens declare their path and their examples

`screen(path, build)` and `screenOf<A>(path, build)`. The path is the deep
link. A screen lists the states it should be checked in as examples.

Examples are part of the screen because they are what makes checking
automatic: every state a screen can be in is rendered without a backend.

### Guards replace in place, they do not redirect

`screen(..., requires: signedIn)` shows the guard's fallback screen where the
guarded screen would be, and switches back when the condition holds. Because
the condition is reactive, there is no "return to where the user was going"
logic to write or get wrong, and a deep link to a guarded screen needs no
special case.

### Forms are state with rules

`field(initial, rules)` is a cell that also knows its problem. `Input` takes
it unchanged. The error shows once the user has changed the field and left
it, or tried to submit. `form(fields, submit:)` owns submit: it runs only
when valid, never twice at once, and keeps what it throws.

Rule names avoid words apps use for variables (`validEmail`, not `email`),
since `final email = field('', [email()])` would not compile.

### Walk-throughs are data, and every case is undone

An example can carry steps: tap, enter, see, gone. They are plain values in
app code, so the app never imports a test library, and the check tool
interprets them. Steps find controls the way a person does, by visible text
or label, which also keeps them readable to an agent.

Each check case runs inside a journal that records every state change and
rolls all of it back afterwards. Cases cannot affect each other, whatever
they type, tap or load.

### Texts are a class, not keys

`byLanguage({'en': Texts(...), 'es': Texts(...)})` picks one value per
language, and the value is an ordinary class the app defines. A language
that misses a text does not compile, a misspelt name does not compile, and
plurals and interpolation are plain functions. No key strings, no generated
code, no separate files to keep in step.

The language in effect is reactive state, so screens update when it changes.
Components get their own texts through the widget tree, because component
build methods are not tracked the way screen builders are.

### A list and its detail are declared once

`screen(..., detail: todoDetail)` is the whole declaration. Navigation
decides what it means: `todoDetail.go(id)` pushes on a narrow screen and
fills the pane beside the list on a wide one. App code has no size checks
and no second navigation path, so there is one thing for a person or an
agent to get right.

### Layout by intent

Components take `Gap` steps and `TextKind` roles, never pixels or text
styles. All colour, spacing, radius and type come from `Tokens`, so a brand
or dark mode is a different `Tokens` value.

A component that should take the remaining space (`ListOf`, `Message`, a
resource view) implements `Fills`; `Page` and `Column` expand it. App code
does not write `Expanded` for the common case.

### Accessibility by construction

* `Check` and `Input` require a `label`, so an unlabelled control does not
  compile.
* Every pressable has a 48 by 48 minimum target, keyboard activation and a
  focus ring.
* The check tool fails on small targets, missing labels and low contrast.

### Featherline reuses the names `Page`, `Column`, `Row`, `Text`

One obvious name per concept matters more for generated code than avoiding a
clash. Raw Flutter is reached with
`import 'package:flutter/widgets.dart' as fl;`.

### Designs are tested against how Flutter and Dart behave

Featherline sits on Flutter's widget tree and Dart's runtime, and a design
that reads well can still fight them. Before a shape for state, scopes or
components is adopted it is tried against the behaviours an app developer
relies on: hot reload, state kept across a reload, rebuild boundaries,
`const`, keys, disposal when a widget leaves the tree, and what the
inspector shows.

The first result of doing so: code that is edited often must live in a
named function or a method. Hot reload swaps the code of named functions
and methods in place, but a function written inline in a top-level `final`
is an object made once, and it keeps its old code. This was measured in the
Dart VM (methods, named functions and tear-offs updated; inline functions
kept in a `final` and functions returned by a set-up call did not) and then
seen in the example on the simulator, where an edit to an inline screen body
did not appear after a hot reload.

So screen bodies are named functions, texts are a function, components are
classes with a `build` method, and a "set up once, return a render
function" style of component was rejected. Widgets stay underneath for the
same reason: a widget class gives a rebuild boundary, `const`, keys, a name
in the inspector, and a method that reloads.

### Any design, from a few pieces

The aim is not a long list of components with options, but that any design
is easy to build. Four pieces carry that:

* `Style` describes a look as one value, including how it changes while
  hovered, pressed, focused, selected, invalid or disabled. Styles layer:
  component, app, instance.
* `Box` draws a style; `Pressable` supplies behaviour and reports what is
  going on.
* `Component` is the class to write your own in.
* The built-in components are drawn from styles too, so the app restyles
  them in its tokens instead of forking them.

`Component` is a thin layer over a Flutter widget, on purpose. Tried
against the checklist above: its `build` is a method, so it hot reloads;
it has its own element, so it rebuilds alone and its state survives a
parent rebuild; it can be `const` and keyed; the inspector shows its name.
What it removes is the ceremony: no `BuildContext`, no separate state class,
no manual subscription.

State for one screen or component comes from `keep('name', create)`, held
by the element and disposed with it. It is keyed by name, not by call
order: order-keyed slots break when an edit adds or removes one during a
hot reload, and forbid asking under a condition.

### Tabs keep state the way Flutter keeps it

A tabbed screen keeps every visited tab mounted and shows one, so each
tab's element, and with it its scroll position and kept state, survives a
switch. Tabs are built on first visit, so opening the app does not start
every tab's loading at once. There is one navigator for the app: a screen
opened from a tab covers the tabs. A navigator per tab was left out; it
doubles the rules for back, deep links and dialogs, and most apps do not
need it.

### The network is part of the framework

Calling a server was first left to the app. A real client showed what that
costs: a hundred lines of headers, JSON, timeouts and error handling that
every app repeats, and a hand-built stand-in server without which no screen
could be checked. `api` takes that over, and its errors are chosen for what
the rest of the framework does with them: `Offline` makes a queued write
wait, `Rejected` sets it aside, `Unauthorized` signs out.

`stub` is part of the same piece on purpose. An app whose screens cannot be
shown without a live server cannot be checked by a tool or built by an
agent, so the stand-in is a first-class thing, answering in the server's
own format through the same code path as the network.

It depends on Dart's `http` package, which is pure Dart, works on the web,
and adds nothing to an app that never calls it.

### The signed-in user is a lifetime

State has four lifetimes: the app, the signed-in user, a screen, a
component. The second had no home at first, and a draft of a larger app
showed the cost: every fetch checked for a token by hand, sign-out needed a
hand-kept list of everything to reset, and that list made the session and
the features import each other in a circle.

A `scope` is keyed by who is signed in. What is made through it is fetched
only while the key is set and reset when the key goes away or changes. Two
details come from how Dart and the device behave:

* Opening a scope resets nothing. At start the key appears when the
  keychain is read back; treating that as a new user would wipe the cache
  kept for this very user.
* Top-level values are created on first use, so a member whose screen was
  never opened in this run does not exist yet, while what it saved in an
  earlier run does. The scope therefore keeps, on the device, the names
  its members save under, and deletes by name at sign-out.

### Signing out names what it resets

`resetAll([...])` takes an explicit list. Resetting "everything" would
also reset things that do not belong to the user, such as the chosen
language, and would depend on which top-level values happen to have been
created yet. A list is one line longer and says what the user owns.

### A type's JSON is described once, as a value

Dart apps cannot inspect their own types, and the language feature that
would have generated serialization was withdrawn. The usual answer is a
code generator, which this project rules out. `shape` takes the constructor
and one line per field, and derives both directions from that single list,
so writing and reading cannot drift apart. The price is that a mismatch
with the constructor shows at run time; the check tool closes that gap by
trying each shape on a sample. If the language gains a built-in way,
`shape` can become a thin wrapper over it without app code changing.

### Saved state is state

`stored('key', initial)` behaves like `state` in every way and is also kept
on the device. Reads stay synchronous: the app root reads storage once
before the first screen, so no screen has to handle "not loaded yet".
Storage sits behind a small `Store` interface. Tests, examples and Plume
use a store in memory, and changes made while an example runs are not
saved, so previewing a screen can never change what the real app has
stored. A value that cannot be read falls back to its starting value
instead of stopping the app.

A secret is the same thing over a second store, the device's protected
storage. Keeping the two apart by function name (`stored`, `secret`) rather
than by an option means the choice is visible wherever the value is
declared, and a secret can never end up in plain storage by a forgotten
flag.

### A permission is state, not a call

Asking for a permission is usually written as a sequence: check, ask, branch,
remember. Here a permission is a value the screen reads, so the screen is
one `switch` over what the user has allowed and it redraws when that
changes, whether through the system's question or the settings. The states
are reduced to what a screen can act on: allowed, may ask, or must go to
settings.

### Offline is two small additions, not a database

A cached resource keeps its last value, and a queued write is kept until it
is sent. Both sit on saved state, so they need no schema and no setup. This
covers the common case, an app that must stay usable in a lift or on a
plane, and deliberately stops short of syncing: there is no merging of
changes made on two devices. An app that needs that needs a real sync
engine, and Featherline should not pretend to be one.

A failed send is treated as "no connection" unless the send function says
the server refused it. Guessing from the network interface was rejected:
it reports a connection behind a captive portal and adds a plugin, while
the send itself is the only reliable evidence.

### Device plugins that cost every app live in their own package

`notify` and its stand-in are in the framework, so screens, tests and
examples can use them. The code that talks to the device is in
`featherline_notifications`, because its plugin requires a change to the
Android build of any app that includes it. The rule: a plugin goes into
`featherline` only if an app that never uses the feature pays nothing for
it. Storage, secrets and permissions pass; notifications do not, and push
will not either.

## The four layers

Each layer is tested by building a real app on it before the next begins.
Anything awkward goes back into the design.

1. **Core** (built): state, resource, screen, components, check tool.
2. **Every app needs** (built): forms and validation, auth guards,
   pagination and pull-to-refresh, walk-through steps in the check tool.
3. **Quality** (in progress): localisation, content width on wide screens,
   `Grid` and `Adaptive` for layouts that change with width, and built-in
   transitions that respect reduced motion (all built). Date, number and
   money formatting is built too, on the `intl` package, the framework's
   one dependency beyond Flutter, and a list shows its detail beside it on
   wide screens. Layer 3 is complete.
4. **Device:** storage and secrets, permissions, offline with queued writes,
   notifications, background work.

The rule for every area: the default must be correct, so app code is written
only where the app differs from it.

## Repository

One repository, several packages, linked by pub workspaces and run with
Melos. The tools reach into the framework (Plume and the check tool share
previews, Quill hooks into state), so a change that touches both lands in
one pull request. Each package still publishes separately.

The check tool is its own package, `featherline_check`, so that apps depend
on a test library only as a dev dependency. It uses the framework's public
API and nothing else, which keeps that API honest: anything a tool needs, an
app author can use too.

## Open questions

* Per-key resource cache with eviction, versus resources that live as long
  as the app (today).
* Screens with more than one argument, and query parameters.
* Text selection handles without Material or Cupertino.
