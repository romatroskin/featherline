# featherline_push_onesignal

Push notifications for [Featherline](https://featherline.puffpuff.dev)
through [OneSignal](https://onesignal.com), on iOS and Android.

`push` is part of `package:featherline`. This package delivers it through
OneSignal. It is separate so that an app carries OneSignal's SDK only if it
chose OneSignal: the same `push` works over
[other carriers](https://featherline.puffpuff.dev/device/push-notifications/#carriers)
or one of your own.

> **Not on pub.dev yet.** The carrier is tested with OneSignal played by the
> tests; it is published once a real push has been seen arriving through
> it. Until then, depend on it from the repository.

## Use

```dart
import 'package:featherline/featherline.dart';
import 'package:featherline_push_onesignal/featherline_push_onesignal.dart';
import 'package:flutter/widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await usePush(OneSignalCarrier('your-onesignal-app-id'));
  runApp(App(home: home, screens: allScreens));
}
```

Then, anywhere:

```dart
final bool on = await push.enable();   // asks the user, opts the device in
push.token                             // the OneSignal subscription ID
push.last                              // a push that arrived while the app is open
await push.follow('roasts');           // a OneSignal tag, roasts = 1
await push.disable();                  // on sign-out: opts the device out
```

A push whose additional data has `open` opens that screen when the user
taps it, also when the tap started the app. In OneSignal's dashboard that
is *Additional Data*; through its API:

```json
{
  "app_id": "your-onesignal-app-id",
  "include_subscription_ids": ["<push.token>"],
  "headings": {"en": "Roast ready"},
  "contents": {"en": "Kestrel, batch 12"},
  "data": {"open": "/roasts/12"}
}
```

## How Featherline's words map to OneSignal's

| Featherline | OneSignal |
|---|---|
| `push.token` | The device's subscription ID |
| `push.enable()` / `push.disable()` | Opt the subscription in / out |
| `push.follow('roasts')` | The tag `roasts` set to `1`; build a segment on it to send to the topic |

Everything else of OneSignal's stays available beside the carrier. To
address a user across devices, call `OneSignal.login(userId)` from
`package:onesignal_flutter` when your session opens.

## Setup

Once per app. None of it can be done from Dart.

1. **Create the app** at [onesignal.com](https://onesignal.com) and copy its
   App ID from *Settings → Keys & IDs*. The App ID is not a secret; the
   REST API key on the same page is, and belongs on your server only.
2. **Android.** OneSignal sends through Firebase Cloud Messaging. Create a
   Firebase project, and upload its service account JSON in OneSignal under
   *Settings → Push & In-App → Google Android*. The app itself needs no
   Firebase files.
3. **iOS.** In Xcode, on the Runner target, under *Signing & Capabilities*,
   add **Push Notifications**, and **Background Modes** with *Remote
   notifications* ticked. In your Apple developer account create a key with
   *Apple Push Notifications service* ticked, and upload its `.p8` file in
   OneSignal under *Settings → Push & In-App → Apple iOS*. Keep that file
   out of the repository.

OneSignal's own guide adds a Notification Service Extension for pictures
and delivery receipts. Pushes arrive without it.

## What to expect

* **In front.** A push that arrives while the app is open is not shown by
  the system; it is in `push.last`, to show your way. Pass
  `showInFront: true` to the carrier to have the system show it too.
* **Behind or closed.** The system shows the push, and a tap opens its
  `open` screen.
* **Permission.** Featherline asks the user, through
  `permission(PermissionKind.notifications)`. The carrier does not ask a
  second time.

## In tests

Nothing here is needed in a test. Screens that use `push` run on
Featherline's stand-in, `MemoryPush`, in tests, examples and the check.
