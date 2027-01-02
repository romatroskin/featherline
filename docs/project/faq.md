# Questions

## Is this a replacement for Flutter?

No. Featherline is a package for Flutter. It sits on Flutter's `widgets`
layer and replaces what apps usually put on top of it: a state library,
a router, an HTTP client, a storage wrapper and Material.

## Does an app look like Material or like iOS?

Neither. Featherline draws its own components and takes their look from
[tokens](../components/theming.md): eight colours, a spacing unit, a
corner radius and a typeface. Text selection, the keyboard, scrolling
and the back gesture behave as the platform does.

## Can I use it without its components?

Yes. `package:featherline/core.dart` is the logic half alone: state,
resources, paged lists, the scope of the signed-in user, forms, shapes,
the server client, saved state and queued writes. It has no widgets in
it. A Material screen reads it through `Watch(() => ...)`. That is also
how an existing app moves over, one feature at a time: see
[Moving an app](../../MIGRATING.md).

## Can I use Flutter widgets inside a Featherline screen?

Yes. Anything from `package:flutter/widgets.dart` works inside a screen:
`CustomPaint`, `Transform`, a map or chart from a package. Material
widgets need a Material app around them, so keep a screen that depends
on them in Material and let it read Featherline's logic.

## Why not Riverpod, Bloc or signals?

They are good libraries, and Featherline's `state` and `computed` will
feel familiar after any of them. The difference is that state here is
one part of a whole: a resource knows how to show itself, a list knows
how to page and refresh, the session forgets a user's data at sign-out,
a write waits for a connection, and the check can put any of it into a
chosen state for an example. Those pieces fit because they were made
together. [One feature, built both ways](../../examples/compare/README.md)
shows the size of the difference, and what it does not show.

## Why does every screen need examples?

Because an example is what makes a screen checkable. The check draws
each one and reports what is wrong; the gallery shows each one; the
pictures tool saves each one. Without examples a screen can only be
judged by running the app and getting to that state by hand, which
nobody does for the failed and empty states.

## What is in it for an AI agent?

One short guide instead of five libraries' worth of conventions; one
place for each kind of code; a check that answers with one line of JSON
saying what is wrong and where; and tools that print an app's structure
and where code breaks the rules. Two write-ups show what happened when
agents were given the guide: [adding a feature](../agent-runs/star.md)
and [moving an app](../agent-runs/migrate.md).

## Which platforms?

It is built on Flutter's `widgets` layer, so it runs where Flutter
runs. Every component has been looked at on the iOS simulator, in light
and dark. The Android emulator was used for earlier versions and for
push notifications. It has not yet been run on a real phone, on the web
or on desktop, though the components handle pointers, keyboards and wide
windows.

## Is it stable?

Not yet. This is version 0.6: the API can still change between minor
versions, and [the known gaps](known-gaps.md) are real. It has more
than 900 tests of its own and its example apps are held to its own check.
[The way to 1.0](roadmap.md) says what has to be true first.

## What does it depend on?

Flutter, `intl` for dates and numbers, `http`, and the plugins behind
saved state, secrets and permissions. Notifications are a separate
package, so an app that does not notify does not carry them.

## What is the licence?

BSD 3-Clause, the licence Flutter uses.
