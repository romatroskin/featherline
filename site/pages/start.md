---
title: Start
description: Add Featherline to a Flutter app and write a first screen.
sidebar:
  order: 1
---

Featherline needs Flutter 3.47 or later.

## Add it to an app

```sh
flutter create my_app
cd my_app
flutter pub add featherline
flutter pub add dev:featherline_check
```

For Android, set `compileSdk = 37` in `android/app/build.gradle.kts`
(a new app says `flutter.compileSdkVersion` there). A plugin Featherline
uses needs it, and the build stops without it.
`dart run featherline_check:doctor` checks this and the other platform
settings for you.

## A first screen

Replace `lib/main.dart`:

```dart
import 'package:featherline/featherline.dart';

final count = state(0);

final home = screen('/', homeView, examples: [
  example('at zero', []),
  example('at twelve', [count.withValue(12)]),
]);

Widget homeView() => Page(title: 'Counter', [
  Text('${count()}', kind: .title),
  Button('Add one', onTap: () => count.set(count() + 1)),
]);

final List<Screen> allScreens = [home];

void main() => runApp(App(title: 'Counter', home: home));
```

Run it with `flutter run`. Three things to notice:

* `count` is a top-level value. The screen reads it with `count()` and
  is drawn again when it changes. There is no `setState` and nothing to
  dispose.
* The screen's body is a named function, `homeView`, so hot reload shows
  an edit to it.
* The screen has examples: the states a user can see, each made by
  putting values in place.

The texts are written in the screen here to keep the first step short. A
real app keeps them in `texts.dart`; the [tutorial](/tutorial/) ends
there.

## Check it

Add `test/check_test.dart`:

```dart
import 'package:featherline_check/featherline_check.dart';
import 'package:my_app/main.dart';

void main() => checkScreens(allScreens);
```

and run `flutter test`. Every example is drawn on a phone and a tablet,
in light and dark, and the last line says what is wrong:

```
FEATHERLINE_CHECK {"ok":true,"screens":1,"cases":8,"problems":[]}
```

## Next

* [The tutorial](/tutorial/): a small real app in six steps.
* [The whole API in brief](/overview/), one page.
* [State](/state/state/), [resources](/state/resources/) and
  [screens](/screens/screens-and-navigation/), the three things the rest
  builds on.
* Building with an AI agent: give it [the agent guide](/agents/the-agent-guide/).
* Coming from Riverpod, Bloc or dio:
  [moving an app](/moving/moving-an-app-to-featherline/).
