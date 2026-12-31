# Kites

One set of Featherline screens, run two ways: as an app that Flutter
draws, and as a website of plain HTML pages written by
[`featherline_html`](../../packages/featherline_html). The screens, the
theme and the data layer in `lib/` are the same files for both.

A list fetched from a server and narrowed by a field and a switch, a page
for each kite, a form that is posted, a list that comes three at a time,
and a counter. The shop's server is a stand-in (`lib/server.dart`).

## As an app

```sh
cd examples/kites
flutter create . --platforms ios,android --project-name kites_example
# Android only: a plugin Featherline uses needs Android level 37 to build.
sed -i '' 's/compileSdk = flutter.compileSdkVersion/compileSdk = 37/' android/app/build.gradle.kts
flutter run
```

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

## Checking it in a browser

After writing the site and its script, this opens it in Chrome without a
window and uses it as a reader would: typing, ticking, sending the form,
asking for more of a list, and changing the window's width.

```sh
dart run tool/browser_check.dart build/site
```

It needs Chrome on the machine (`CHROME` says where, if it is not found)
and no package: `tool/browser.dart` drives it with `dart:io` alone.
