# Testing an app

A Featherline app has four test files. Three of them are a few lines
each, because the framework does the work; the fourth holds what the
app actually does.

| File | What it proves | Needs drawing |
|---|---|---|
| `test/logic_test.dart` | the behaviour: what loads, what a failure shows, what a write changes | no |
| `test/app_test.dart` | the app from start to finish, on screen | yes |
| `test/check_test.dart` | every example of every screen fits and can be used | yes |
| `test/pictures_test.dart` | nothing; it saves a picture of every example to look at | yes |

## Logic tests

Logic files have no widgets in them, so their tests call functions and
read state. A stand-in server answers in place of the real one.

```dart
import 'package:featherline/core.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> settle() async {                 // lets answers arrive
  for (var i = 0; i < 10; i++) { await Future<void>.delayed(Duration.zero); }
}

void main() {
  final shown = <Effect>[];
  void show(void Function() read) => shown.add(effect(read));

  setUp(() async {
    server.use(sample.answer);                // the stand-in answers
    sample.reset();
    await openStore(MemoryStore());           // an empty device
    await openSecretStore(MemoryStore());     // an empty keychain
    signOut();
    show(() => todos());                      // stands in for a screen
  });
  tearDown(() { for (final e in shown) { e.dispose(); } shown.clear(); });

  test('ticking a todo shows at once and is sent', () async {
    await signIn();
    setDone(todos.data!.first, true);
    expect(todos.data!.first.done, true);     // at once
    await settle();
    expect(sample.calls, contains('PUT /todos/1/done'));
  });

  test('a tick made offline waits and is sent later', () async {
    await signIn();
    sample.reachable = false;
    setDone(todos.data!.first, true);
    await settle();
    sample.reachable = true;
    await outbox.flush();
    expect(sample.calls, contains('PUT /todos/1/done'));
  });
}
```

Three things to know:

* **Nothing loads unless something reads it.** A resource fetches when a
  screen shows it. In a test, an `effect` that reads it stands in for
  the screen.
* **Each test starts clean** by opening empty stores and signing out.
* **The stand-in can misbehave.** `sample.reachable = false` cuts the
  connection, `sample.fail('GET /todos', const Reply(500))` breaks one
  route, and `stub({...}, accepts: ...)` refuses a wrong token.

Name tests by what the user would notice: "what was loaded shows at the
next start, also without a connection", not "cache returns list".

## The app on screen

One test that goes through the app the way a person does:

```dart
testWidgets('sign in, add a todo, sign out', (tester) async {
  server.use(sample.answer);
  await tester.pumpWidget(App(home: home, screens: screens,
      store: MemoryStore(), secrets: MemoryStore()));
  await tester.pump(const Duration(milliseconds: 350));

  await tester.enterText(find.byType(EditableText), 'sample-token');
  await tester.tap(find.text('Sign in'));
  await tester.pump(const Duration(milliseconds: 350));
  expect(find.text('Todos'), findsOneWidget);
});
```

`store:` and `secrets:` keep the test off the real device.

## The check

```dart
void main() => checkScreens(allScreens);
```

Draws every example of every screen on a phone and a tablet, in light
and dark, and in each language given, performs each example's
walk-through, and fails with a list of what is wrong. See
[Examples and the check tool](examples-and-the-check-tool.md).

## Pictures

```dart
void main() => pictureScreens(allScreens);
```

Saves a picture of every example to `build/pictures`, with a gallery
page. The check proves a screen fits and can be used; only a picture
shows whether it looks right. See
[Pictures of every screen](../../packages/featherline_check/README.md).
