# featherline_plume

Plume is the gallery for [Featherline](https://pub.dev/packages/featherline) apps. Give it an app's
screens and it shows every example of every screen:

* at a device size (phone, small phone, tablet, a phone folded like a
  book, or filling the window)
* in light or dark
* at normal, larger or double text size
* in each of the app's languages, with `Plume(allScreens, locales: ['en', 'es'])`

The screen in the frame is live. It can be tapped, typed into and navigated,
and **Reset** puts it back as the example describes. Whatever is done in one
example is undone when another is picked.

## Use

Add a second entry point next to `main.dart`:

```dart
// lib/plume.dart
import 'package:featherline/featherline.dart';
import 'package:featherline_plume/featherline_plume.dart';

import 'main.dart';

void main() => runApp(Plume(allScreens));
```

```sh
flutter run -t lib/plume.dart
```

Run it with `flutter run` directly, not through a task runner such as Melos:
the keys `r` (hot reload), `R` (restart) and `q` (quit) only work when
Flutter reads the terminal itself.

On a wide window the list of examples sits beside the frame. On a phone the
**Screens** button opens the list.

## Not yet

* Performing an example's walk-through steps. Plume lists them; the check
  tool performs them.
* Showing several sizes side by side.
* Editing tokens. That is Preen.

## Every state of a component

`PlumeStates` shows components of your own in every state at once. Give it
the same map as `checkComponents`:

```dart
// lib/states.dart
import 'package:featherline/featherline.dart';
import 'package:featherline_plume/featherline_plume.dart';

void main() => runApp(PlumeStates(components));

final components = <String, Widget Function()>{
  'Chip': () => Chip('Honey', onTap: () {}),
  'Chip, chosen': () => Chip('Honey', chosen: true, onTap: () {}),
  'Chip, switched off': () => const Chip('Honey', onTap: null),
};
```

```sh
flutter run -t lib/states.dart
```

Each entry is shown at rest, under the pointer, held down and focused from
the keyboard, in light and in dark, side by side, at a text size chosen at
the top. On a narrow window the states follow one another.

The check tool says whether those states pass. This shows what they look
like, which is what a check cannot judge: a label that is missing, words
that sit off-centre, a highlight that looks cramped.

```dart
// test/components_test.dart: the same map, checked
void main() => checkComponents(components);
```

The copies are live. A component that is switched off has no states to
show, so its copies all look the same.

## Licence

BSD 3-Clause. See [LICENSE](https://github.com/romatroskin/featherline/blob/main/packages/featherline_plume/LICENSE).
