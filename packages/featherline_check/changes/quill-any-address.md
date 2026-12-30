* `quill` takes any address `flutter run` prints, also the link to Flutter
  DevTools, so an app started with a plain `flutter run` needs no restart:
  `dart run featherline_check:quill tab --uri "<the link>"`.
* Quill's page has its commands on `quill` for a script: `see()`,
  `tap(name)`, `enter(name, text)`, `picture()`. An agent with a browser
  and no shell can drive the app by name.
