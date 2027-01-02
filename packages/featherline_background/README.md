# featherline_background

Work that goes on when a [Featherline](https://pub.dev/packages/featherline)
app is not in front.

* **A call under way gets time to finish.** The user sends a comment and
  switches apps: iOS would stop the app within seconds and the call with
  it. With this package the app asks for a little more time, about half a
  minute, whenever a call to a server is under way. Nothing to write.
* **Tasks that run later.** "Send what is waiting when there is a
  connection", "refresh every few hours": the system's own scheduler runs
  them, whether the app is open or not.

It is built on [`workmanager`](https://pub.dev/packages/workmanager), which
hands tasks to WorkManager on Android and BGTaskScheduler on iOS.

## Use

```dart
import 'package:featherline/featherline.dart';
import 'package:featherline_background/featherline_background.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await useBackground(tasks: inBackground);
  runApp(App(home: home));
}

// What the system starts when a task is due. It is started on its own,
// without `main`, so it names the tasks itself.
@pragma('vm:entry-point')
void inBackground() => runBackground({
  'dev.example.roasts.sync': () => outbox.flush(),
});
```

Then, anywhere in the app:

```dart
// Again and again, about this often, while there is a connection.
await background.every('dev.example.roasts.sync', const Duration(hours: 4));

// Once, as soon as the system allows.
await background.soon('dev.example.roasts.sync');

await background.stop('dev.example.roasts.sync');
```

`useBackground()` with no tasks is enough for calls to get time to finish.

A task is a function that returns a future. It is done when the future
completes; if it throws, Android tries it again later. Saved state and
secrets (`stored`, `secret`) are open before it runs, so it can read a
token and send what is waiting. It has no screen: it cannot show anything
or ask the user.

## What the system decides

The moment is the system's, not the app's.

* **Android** runs a repeating task no more often than every fifteen
  minutes, and may hold it back to save the battery. Some makers' battery
  savers stop tasks of apps that are seldom opened.
* **iOS** runs a repeating task when it judges the app is used, which can
  be once a day or less, and never for an app the user has swiped away
  until it is opened again. A task for `soon` runs when the device is
  idle, often while it charges.

So this is for work that should happen sometime soon, not at a set time.
For a set time, show a notification (`featherline_notifications`) or send
a push.

## Setup

### Android

None.

### iOS

A task's name is an identifier the app declares. In `ios/Runner/Info.plist`:

```xml
<key>UIBackgroundModes</key>
<array>
  <string>fetch</string>
  <string>processing</string>
</array>
<key>BGTaskSchedulerPermittedIdentifiers</key>
<array>
  <string>dev.example.roasts.sync</string>
  <string>dev.example.roasts.send</string>
</array>
```

The name given to `every` and `soon` must be exactly one of these.

Each name is also made known when the app starts, in
`ios/Runner/AppDelegate.swift`: one line per name, for `every` and for
`soon`. **Without its line the app stops the moment the task is asked
for**: iOS ends an app that schedules a task it was not told about at the
start, and Dart cannot catch that. The same place makes the plugins a
task uses (saved state, the network) known to it:

```swift
import Flutter
import UIKit
import workmanager_apple

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // A name given to `every`:
    WorkmanagerPlugin.registerPeriodicTask(withIdentifier: "dev.example.roasts.sync", earliestBeginInSeconds: nil)
    // A name given to `soon`:
    WorkmanagerPlugin.registerBGProcessingTask(withIdentifier: "dev.example.roasts.send")
    WorkmanagerPlugin.registerLaunchHandlers()
    WorkmanagerPlugin.setPluginRegistrantCallback { registry in
      GeneratedPluginRegistrant.register(with: registry)
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }
}
```

Time for a call to finish needs none of this: only `useBackground()`.

To try a task without waiting for the system, pause the app in Xcode and
run in its console:

```
e -l objc -- (void)[[BGTaskScheduler sharedScheduler] _simulateLaunchForTaskWithIdentifier:@"dev.example.roasts.sync"]
```

## Good to know

* On Android a task that is due can run while the app is open. It runs
  apart from the screen, in the same process.
* On Android, when an app is removed and installed again, the system can
  bring back saved secrets it can no longer read. They are dropped, and
  the person signs in again. This is the secure storage, not this package.
* On an iOS simulator the system schedules nothing: a task is tried on a
  real device. On an iPhone a debug build's Dart code reports itself as
  `simarm64`: that is how Flutter runs it there, not the simulator.

## What it does not do

* Carry a large download or upload on while the app is closed. A download
  that stops goes on from where it stopped the next time it is asked for
  (`featherline` 0.6.10); a task can ask for it.
* Run at a set time, or more often than the system allows.
* Tell the open app what a task saved. Saved state is read when the app
  starts: what a task saves while the app is open shows the next time it
  starts.
* Anything on the web, macOS, Windows or Linux: there `background.every`
  and `background.soon` do nothing.
