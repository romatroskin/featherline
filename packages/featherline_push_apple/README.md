# featherline_push_apple

Push notifications for [Featherline](https://featherline.puffpuff.dev)
straight from Apple's push service, on iOS, with no other service in the
app.

`push` is part of `package:featherline`. This package delivers it with
nothing between the app and Apple: no Firebase, no SDK, no account besides
your Apple developer one. Your server talks to Apple itself. For a service
that does that part for you, see the
[other carriers](https://featherline.puffpuff.dev/device/push-notifications/#carriers).

## Use

```dart
import 'package:featherline/featherline.dart';
import 'package:featherline_push_apple/featherline_push_apple.dart';
import 'package:flutter/widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await usePush(AppleCarrier());
  runApp(App(home: home, screens: allScreens));
}
```

Then, anywhere:

```dart
final bool on = await push.enable();   // asks the user, registers with Apple
push.token                             // the device token, in hexadecimal
push.last                              // a push that arrived while the app is open
await push.disable();                  // on sign-out
```

A push with `open` beside `aps` opens that screen when the user taps it,
also when the tap started the app:

```json
{
  "aps": {"alert": {"title": "Roast ready", "body": "Kestrel, batch 12"}},
  "open": "/roasts/12"
}
```

Everything beside `aps` is the push's `data`.

On Android and every other platform the carrier does nothing and
`push.enable()` answers `false`, so one `main` serves an app that pushes on
iOS only. For both phones, use a carrier that covers both.

## Setup

Once per app. None of it can be done from Dart.

1. **In Xcode**, on the Runner target, under *Signing & Capabilities*, add
   **Push Notifications**. Without it Apple gives the device no token and
   `push.enable()` answers `false`.
2. **For your server**, create a key in your Apple developer account with
   *Apple Push Notifications service* ticked and download its `.p8` file.
   Your server signs its requests to Apple with it. It never goes in the
   app or the repository.
3. **Send.** Your server posts the JSON above to
   `https://api.push.apple.com/3/device/<push.token>`, or to
   `api.sandbox.push.apple.com` for a build run from Xcode, with the app's
   bundle ID in the `apns-topic` header.

## Try it with no key and no server

The iOS simulator takes a push from a file:

```sh
xcrun simctl push booted <your.bundle.id> roast.apns
```

The [example](example) is a small app with such a file.

## What to expect

* **In front.** A push that arrives while the app is open is not shown by
  the system; it is in `push.last`, to show your way. Pass
  `showInFront: true` to the carrier to have the system show it too.
* **Behind or closed.** The system shows the push, and a tap opens its
  `open` screen.
* **Topics.** Apple's service has none, so `push.follow` throws an
  `UnsupportedError`. Keep who follows what on your server.
* **Beside `featherline_notifications`.** Both work in one app: this
  package answers for pushes only and leaves the notifications the app
  schedules itself alone.
* **Your own notification delegate.** If the app sets
  `UNUserNotificationCenter.current().delegate` itself, it must pass
  `willPresent` and `didReceive` on to Flutter's app delegate, or pushes
  and taps do not reach Dart.

## In tests

Nothing here is needed in a test. Screens that use `push` run on
Featherline's stand-in, `MemoryPush`, in tests, examples and the check.
