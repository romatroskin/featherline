# featherline_notifications

Local notifications for [Featherline](https://featherline.puffpuff.dev):
reminders the app schedules itself, with no server.

`notify` is part of `package:featherline`. This package connects it to the
device. It is separate because the plugin underneath needs a change to the
Android build of every app that includes it, and apps without notifications
should not pay for that.

## Use

```dart
import 'package:featherline/featherline.dart';
import 'package:featherline_notifications/featherline_notifications.dart';

Future<void> main() async {
  await useDeviceNotifications();
  runApp(App(home: todoList, screens: allScreens));
}
```

Then, anywhere:

```dart
await notify(
  'Buy milk',
  body: 'Oat, two cartons.',
  at: tomorrowAt9,
  id: 'todo-1',          // to replace or cancel it later
  open: '/todos/1',      // the screen a tap opens
);

await cancelNotice('todo-1');
scheduledNotices();      // what is still to come, soonest first
```

The first `notify` asks the user for permission. Without
`useDeviceNotifications()` nothing reaches the device, which is what tests,
examples and Plume rely on.

## Platform setup

These are the plugin's requirements and cannot be done from Dart.

**iOS.** With Swift packages (Flutter's default now) the notification
permission is on already. Only an app still on CocoaPods turns it on in
`ios/Podfile`, inside the `post_install` block:

```ruby
config.build_settings['GCC_PREPROCESSOR_DEFINITIONS'] ||= ['$(inherited)', 'PERMISSION_NOTIFICATIONS=1']
```

**Android.** Turn on core library desugaring in `android/app/build.gradle.kts`:

```kotlin
android {
    compileOptions {
        isCoreLibraryDesugaringEnabled = true
    }
}
dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
```

and declare the permission and the receivers for scheduled notifications
in `AndroidManifest.xml`:

```xml
<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>

<application>
  <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver"/>
  <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
    <intent-filter>
      <action android:name="android.intent.action.BOOT_COMPLETED"/>
    </intent-filter>
  </receiver>
</application>
```

The [flutter_local_notifications](https://pub.dev/packages/flutter_local_notifications)
page has the full notes.

## What is verified

The tests run the package against a stand-in for the plugin's channel: the
right calls are made for showing, scheduling and cancelling, and a tap opens
its path. No notification has been shown on a real device yet.

## Limits

* Scheduled times on Android are approximate, to avoid asking for the
  exact-alarm permission.
* One-off notifications only; nothing repeats.
* These are notifications the app schedules itself. A message sent by a
  server is a push, which is part of Featherline with its own packages:
  see [push notifications](https://featherline.puffpuff.dev/device/push-notifications/).

## Licence

BSD 3-Clause. See `LICENSE`.
