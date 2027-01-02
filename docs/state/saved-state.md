# Saved state

```dart
final theme = stored('theme', 'system');
theme.set('dark');   // saved; still 'dark' after the app restarts
```

`stored` is `state` that outlives the app. Text, numbers, booleans and null
work as they are; anything else says how to become JSON and back:

```dart
final recent = stored<List<String>>(
  'recent',
  const [],
  fromJson: (json) => (json as List).cast<String>(),
);
```

There is nothing to set up: `App` reads saved values before it shows the
first screen. Under `flutter test`, in examples and in Plume, saved state
stays in memory, and `App(store: MemoryStore({'theme': '"dark"'}))` starts
a test from chosen values. `clear()` forgets a value. If the device's
storage fails, the app keeps working in memory and `storeError()` says what
went wrong.

It is for small things such as settings and drafts. It is not encrypted, so
do not keep passwords or tokens in it.

A value is written as it changes, and nothing waits for the disk. Work
that ends as soon as it is done (a task in the background) awaits
`whenSaved()` first; `featherline_background` does that for its tasks.
