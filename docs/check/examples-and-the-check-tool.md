# Examples and the check tool

```dart
final todoList = screen('/', todoListView, examples: [
  example('empty', [todos.withData([])]),
  example('loading', [todos.pending()]),
  example('failed', [todos.failing('No connection')]),
]);
```

The check tool is a separate package, `featherline_check`, added as a dev
dependency so apps do not ship a test library. In `test/check_test.dart`:

```dart
import 'package:featherline_check/featherline_check.dart';

void main() => checkScreens([todoList, todoDetail]);
```

An example can also walk through the screen. The check tool performs each
step and re-checks everything after it:

```dart
example('save empty').then([
  .tap('Save'),
  .see('Give the todo a title'),
  .enter('Title', 'Water the plants'),
  .gone('Give the todo a title'),
])
```

`tap` finds a control by its text, or a checkbox by its label. `enter` finds
an input by its label. Navigation works inside a walk-through. Whatever a
case changes is undone before the next one runs.

`flutter test` then renders every example at phone and tablet size in light
and dark, and prints one line starting with `FEATHERLINE_CHECK` holding JSON (also
written to `build/featherline_check.json`):

```json
{"ok": false, "screens": 2, "cases": 28, "problems": [
  {"kind": "overflow", "screen": "/", "example": "loaded",
   "size": "phone", "theme": "light", "message": "..."}
]}
```

Problem kinds: `exception`, `overflow`, `tap-target`, `label`, `contrast`,
`tokens`, `no-examples`, `step`. A problem found during a walk-through also
carries a `step` field such as `2: see "Give the todo a title"`.

State a screen makes for itself with `keep` does not exist until the
screen opens, so an example names it and says what to override once it has
been made:

```dart
example('still finding out', [
  kept<RepoStar>('star', (star) => [star.starred.pending()]),
])
```
