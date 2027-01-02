# featherline_push_firebase

Push notifications for [Featherline](https://featherline.puffpuff.dev)
through Firebase Cloud Messaging, on iOS, Android and macOS.

`push` is part of `package:featherline`. This package delivers it through
Firebase. It is separate so that an app pays for Firebase only if it chose
Firebase: the same `push` works over
[other carriers](https://featherline.puffpuff.dev/device/push-notifications/#carriers)
or one of your own.

> **Seen working on Android**, with a real Firebase project: the token, a
> push with the app in front and behind, and a tap that opens its screen.
> **Not yet seen on iOS or macOS**, where it is covered by tests only.

## Use

```dart
import 'package:featherline/featherline.dart';
import 'package:featherline_push_firebase/featherline_push_firebase.dart';
import 'package:flutter/widgets.dart';

import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await usePush(FirebaseCarrier(options: DefaultFirebaseOptions.currentPlatform));
  runApp(App(home: home, screens: allScreens));
}
```

Then, anywhere:

```dart
final bool on = await push.enable();   // asks the user, registers the device
push.token                             // the address your server sends to
push.last                              // a push that arrived while the app is open
await push.follow('roasts');           // a Firebase topic
await push.disable();                  // on sign-out
```

A push whose data has `open` opens that screen when the user taps it, also
when the tap starts the app:

```json
{
  "message": {
    "token": "<push.token>",
    "notification": {"title": "Roast ready", "body": "Kestrel, batch 12"},
    "data": {"open": "/roasts/12"}
  }
}
```

If the app already starts Firebase for another of its services, leave
`options` out: `FirebaseCarrier()` uses the Firebase that is running.

## Setup

Once per app. None of it can be done from Dart.

1. **Create the Firebase project** at
   [console.firebase.google.com](https://console.firebase.google.com).
2. **Connect the app.** In the app's folder:

   ```sh
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```

   It registers the iOS and Android apps with the project and writes
   `lib/firebase_options.dart`.
3. **iOS and macOS.** In Xcode, on the Runner target, under *Signing &
   Capabilities*, add **Push Notifications**, and **Background Modes** with
   *Remote notifications* ticked. Then give Firebase a way to reach Apple:
   in your Apple developer account create a key with *Apple Push
   Notifications service* ticked, and upload its `.p8` file in the Firebase
   console under *Project settings → Cloud Messaging*. Keep that file out of
   the repository.
4. **Android.** Firebase needs Android 7 (`minSdk 24`) or newer, and the
   app has to compile against Android 37: in
   `android/app/build.gradle.kts`, `compileSdk = 37`.
   `dart run featherline_check:doctor` reports this and the other platform
   settings.

If `flutterfire configure` stops at iOS with `unknown ISA
XCLocalSwiftPackageReference`, the `xcodeproj` Ruby gem on the Mac is older
than Flutter's Swift packages: `sudo gem install xcodeproj` updates it.

## Token or installation ID

Firebase addresses a device in one of two ways, and an app uses one.

* **By token**, the default here. It needs nothing beyond the setup above.
  Firebase has marked this way deprecated, and it still works.
* **By installation ID**, the way Firebase is moving to. Switch it on in the
  platform files, then pass `byInstallation: true`:

  ```xml
  <!-- android/app/src/main/AndroidManifest.xml, inside <application> -->
  <meta-data android:name="firebase_messaging_installation_id_enabled" android:value="true" />
  ```

  ```xml
  <!-- ios/Runner/Info.plist -->
  <key>FirebaseMessagingInstallationIdEnabled</key>
  <true/>
  ```

  ```dart
  await usePush(FirebaseCarrier(options: ..., byInstallation: true));
  ```

  `push.token` is then the installation ID, and your server sends to that.

The two cannot be mixed: with the setting on, the token calls fail, and
without it the installation calls do.

## What to expect

* **In front.** A push that arrives while the app is open is not shown by
  the system. It is in `push.last`; show it your way, for example with
  `toast`.
* **Behind or closed.** The system shows a push that has a `notification`
  part, and a tap opens its `open` screen.
* **Data-only pushes** reach the app while it is in front, and, with
  `whenClosed`, while it is behind or closed: see below.
* **The iOS simulator** receives pushes on a Mac with Apple silicon. If
  `push.enable()` answers `false` there, Apple gave the device no address:
  check the capability in step 3.

## A push while the app is closed

A push can do work before anyone taps it: save what it brought, fetch
what is new, so it is there when the app is opened.

```dart
@pragma('vm:entry-point')
Future<void> whenClosed(PushMessage push) async {
  unread.update((int n) => n + 1);          // a `stored`
}

await usePush(FirebaseCarrier(
  options: DefaultFirebaseOptions.currentPlatform,
  whenClosed: whenClosed,
));
```

The system starts that function on its own, without `main` and without a
screen. So it is a function at the top of a file, marked
`@pragma('vm:entry-point')`; anything else is refused when the carrier is
made. Saved state and secrets are open in it, and what it saves is on the
disk when it is done. The open app sees that the next time it starts.

What a server has to send:

* **Android.** Any push starts it; a data-only one with
  `"priority": "high"` starts it soonest.
* **iOS.** Only a push with `"content-available": 1` in its `apns`
  payload, and *Background Modes → Background fetch* ticked beside *Remote
  notifications* (step 3). iOS decides how often it allows this, gives the
  function about thirty seconds, and does not start it at all for an app
  the user has swiped away.

It is not the place to show anything: a push with a `notification` part
is shown by the system, as before.

## In tests

Nothing here is needed in a test. Screens that use `push` run on
Featherline's stand-in, `MemoryPush`, in tests, examples and the check.
