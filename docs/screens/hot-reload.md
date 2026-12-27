# Hot reload

Write a screen's body as a named function and pass it to `screen`, as
above. Hot reload replaces the code of named functions and methods. It
cannot reach a function written inline inside a `final`, because that
function was created once when the app started and keeps running its old
code until a restart. So this reloads:

```dart
final home = screen('/', homeView);
Widget homeView() => Page(title: 'Home', [...]);
```

and this needs a restart after every edit:

```dart
final home = screen('/', () => Page(title: 'Home', [...]));
```

The check tool reports an inline body as a `hot-reload` problem. Texts
follow the same rule, which is why they are a function
(`Texts texts() => byLanguage({...})`) and not a `final`.

Other things kept in a `final`, such as `state`, `computed`, `resource`
and a screen's list of examples, are created once and need a restart when
their declaration changes. That is how Dart treats every top-level value.
