# featherline_check

The check tool for [Featherline](../featherline). It renders every example of
every screen at phone and tablet size, in light and dark, performs each
example's walk-through steps, and reports what is wrong as JSON.

Add it as a dev dependency, then in `test/check_test.dart`:

```dart
import 'package:featherline_check/featherline_check.dart';
import 'package:my_app/main.dart';

void main() => checkScreens([home, detail]);
```

Run `flutter test`. The report is printed on one line starting with
`FEATHERLINE_CHECK` and written to `build/featherline_check.json`:

```json
{"ok": false, "screens": 2, "cases": 28, "problems": [
  {"kind": "overflow", "screen": "/", "example": "loaded",
   "size": "phone", "theme": "light", "message": "..."}
]}
```

Problem kinds: `exception`, `overflow`, `tap-target`, `label`, `contrast`,
`tokens`, `no-examples`, `step`. A problem found during a walk-through also
carries a `step` field such as `2: see "Give the todo a title"`.

Whatever a case changes, by typing, tapping or loading, is undone before the
next case runs.
