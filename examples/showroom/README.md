# Showroom

One screen for each kind of component, to look at on a device: text and
buttons, rows with checks and switches, lists and their states, text
fields, every way to choose a value, layout, pictures and carousels,
questions and sheets, tooltips and menus, things that move (accordion,
progress, skeleton), badges, avatars and callouts, swipe and drag,
drawing, styles and a component made from scratch, sliders and steppers,
dates, a table, toast and drawer, segments, Markdown text that can be
selected and copied, different content in one scroll, and tabs.

Everything here has been looked at on the iOS simulator, in light and in
dark; the two newest screens, One scroll and Tabs, in light only so far. That look found what no check had: labels that were missing, a
highlight that was cramped, words off-centre in a pill. It is why the
Showroom exists.

The platform folders are not in the repository. Make them once, then run:

```sh
cd examples/showroom
flutter create . --platforms ios,android --project-name showroom_example
# Android only: a plugin Featherline uses needs Android level 37 to build.
sed -i '' 's/compileSdk = flutter.compileSdkVersion/compileSdk = 37/' android/app/build.gradle.kts
flutter run
```

Without the `sed` line an Android build stops with "requires libraries
and applications that depend on it to compile against version 37".
`dart run featherline_check:doctor` says the same before you build. On
Linux, `sed -i` without the `''`.

`flutter test` runs the check tool over every screen and over the chip in
`lib/looks.dart`, a component made from scratch.
