# Kites

One set of Featherline screens, run two ways: as an app that Flutter
draws, and as a website of plain HTML pages written by
[`featherline_html`](../../packages/featherline_html). The screens, the
theme and the data layer in `lib/` are the same files for both.

It is a shop: a front page, a page for each kite, a cart that is kept
from one visit to the next, a checkout behind a sign-in, and the
customer's own orders (`lib/store.dart`). Around it: a list fetched from a
server and narrowed by a field and a switch, a form that is posted, a list
that comes three at a time, a list put in order by hand, and one of each
component. The shop's server is a stand-in (`lib/server.dart`).

**See it as a website: [featherline.puffpuff.dev/kites](https://featherline.puffpuff.dev/kites/).**

## As an app

The platform folders are made on each computer, and are not in the
repository:

```sh
cd examples/kites
flutter create . --platforms ios,android,macos --project-name kites_example
# Android only: a plugin Featherline uses needs Android level 37 to build.
sed -i '' 's/compileSdk = flutter.compileSdkVersion/compileSdk = 37/' android/app/build.gradle.kts
flutter run                 # a phone or a tablet: pick the device with -d
flutter run -d macos        # the desktop
```

The app also does a little work when it is not in front
(`lib/background.dart`, with `featherline_background`): a call under way
gets time to finish, and every few hours it notes that it ran, which the
More tab then shows. On Android that needs nothing. On iOS the task's
name goes in `ios/Runner/Info.plist` and in `AppDelegate.swift`, which
also makes the plugins known to it. Without the line in `AppDelegate.swift`
the app stops at the start. Both are in
[the package's README](../../packages/featherline_background/README.md),
with `dev.puffpuff.kites.tidy` as the name.

## As a website

```sh
cd examples/kites
dart run featherline_html:site tool/site.dart build/site             # the pages
dart run featherline_html:site --js web/main.dart build/site/app.js   # the app, for the browser
python3 -m http.server -d build/site 8080                             # then open http://localhost:8080
```

Or written when asked for, by a server, with data as fresh as each
request:

```sh
dart run featherline_html:site tool/serve.dart 8080
```

`flutter test` runs the screens as an app; the commands above are run in
the repository's checks.

The website at featherline.puffpuff.dev/kites is this example, built by
`tool/demo.sh` into `site/public/kites` and committed: written for the
address `/kites`, and compiled with the stand-in server inside, since
nothing is behind it.

## Checking it in a browser

After writing the site and its script, this opens it in Chrome without a
window and uses it as a reader would: typing, ticking, sending the form,
asking for more of a list, and changing the window's width.

```sh
dart run tool/browser_check.dart build/site
```

It needs Chrome on the machine (`CHROME` says where, if it is not found)
and no package: `tool/browser.dart` drives it with `dart:io` alone.
