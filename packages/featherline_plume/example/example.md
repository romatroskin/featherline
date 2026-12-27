# Example

A second entry point next to `main.dart`:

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

Plume then shows every screen of the app and every example of each, at
any device size, in light or dark, at any text size.
