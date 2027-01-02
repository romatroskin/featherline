# Is Featherline right for your app?

An honest comparison with the usual stack: a state library (Riverpod or
Bloc), an HTTP client (dio or http), a router (go_router) and Material or
Cupertino components.

## What you get

* **Less code, in one style.** One feature built both ways against the
  same tests came to 111 lines in 3 files with Featherline and 606 lines
  in 9 files with Riverpod, dio, go_router and Material.
  [`examples/compare`](../../examples/compare/README.md) holds both and
  says what those numbers do and do not show.
* **Parts made together.** State, data from a server, screens, saved
  state, offline writes and the signed-in user know about each other.
  State declared under the session is forgotten at sign-out without code
  for it; a resource shows its loading, empty and failed states without
  a widget for each.
* **A verdict on every screen.** Each screen declares the states a user
  can see. The check draws them all and reports overflow, contrast, tap
  targets and missing labels as one line of JSON.
* **Built for agents as well as people.** One guide short enough to read
  whole, commands that print an app's structure, and Quill, which lets an
  agent look at the running app and press what is on screen.
  [Three runs](../agent-runs/star.md) are written up, with what went
  wrong in each.

## What you give up

* **Material and Cupertino.** Featherline has its own components, drawn
  from tokens you set. They do not look like either platform's, and
  widget packages that expect a Material theme around them do not fit
  without one. Raw Flutter widgets do work beside Featherline's, and
  plugins that have no interface (camera, files, maps as a view) are
  unaffected.
* **A large community.** Featherline is new and has one maintainer. A
  question has few answers online; the manual, the source and the issue
  tracker are what there is.
* **What the team already knows.** Riverpod or Bloc knowledge does not
  carry over name for name. The ideas are close (a value that is
  followed, data that loads), and there is a
  [guide for moving an app](../../MIGRATING.md).
* **A settled API.** This is version 0.6. Names can still change between
  minor versions; the changelog says what to do each time.
* **Coverage of every case.** [The known gaps](known-gaps.md) are real:
  nothing runs in the background at a set time, and a list with no
  height of its own builds all its rows.

## What has and has not been checked

* Every package's tests and the check run on each change.
* Every component has been looked at on the iOS simulator, in light and
  dark. Android was run in earlier versions and for push notifications.
* **On a real phone only for the performance run** (an iPhone), not as a pass through the screens, and not on an Android phone. **Not with VoiceOver or
  TalkBack.** Not on the web or on desktop.
* **Performance has been measured on one phone.** Against the same
  feature built with the usual stack: the app was about a tenth smaller,
  it started as fast, and its frames took about a quarter less work to
  build, with none over the 8.3 ms a 120 a second screen allows, and it used
  about a tenth less memory. Android phones have not been measured. [The numbers and how they
  were taken](performance.md) are written down, and the script is in the
  repository.

## A fit

* A new app, or a new part of one, where one small team or an agent
  builds most of it.
* An app with its own look, not Material's.
* Phone apps on iOS and Android that sign in, load lists, edit and work
  offline: what the example apps do.

## Not a fit, for now

* A large app in the middle of its life, with a Material design and many
  widget packages. Moving it is real work; see the guide before deciding.
* An app that must look native on each platform.
* An app whose users depend on a screen reader, until VoiceOver and
  TalkBack have been checked.
* Anything where a 0.x dependency with one maintainer is not acceptable.
