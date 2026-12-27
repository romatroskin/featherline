# Example

In `test/check_test.dart` of an app built with Featherline:

```dart
import 'package:featherline_check/featherline_check.dart';
import 'package:my_app/main.dart';

void main() => checkScreens(allScreens);
```

`flutter test` then draws every example of every screen on a phone and a
tablet, in light and dark, performs each walk-through, and ends with one
line:

```
FEATHERLINE_CHECK {"ok":true,"screens":4,"cases":152,"problems":[]}
```

A picture of every example, in `test/pictures_test.dart`:

```dart
import 'package:featherline_check/pictures.dart';
import 'package:my_app/main.dart';

void main() => pictureScreens(allScreens);
```

And from the app's folder:

```sh
dart run featherline_check:rules    # where the code breaks the guide's rules
dart run featherline_check:map      # the app's screens, state and server calls
dart run featherline_check:doctor   # what the Android and iOS files lack
dart run featherline_check:survey   # what moving an existing app would involve
```
