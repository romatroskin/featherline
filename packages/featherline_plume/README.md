# featherline_plume

Plume is the gallery for [Featherline](https://pub.dev/packages/featherline) apps. Give it an app's
screens and it shows every example of every screen:

* at a device size (phone, small phone, tablet, or filling the window)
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

## Licence

BSD 3-Clause. See [LICENSE](https://github.com/romatroskin/featherline/blob/main/packages/featherline_plume/LICENSE).
