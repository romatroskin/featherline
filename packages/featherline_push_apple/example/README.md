# Example

A small app to see a push arrive and open a screen, on the iOS simulator,
with no Apple key and no server.

The platform folder is not in the repository. Make it once, then run:

```sh
cd packages/featherline_push_apple/example
flutter create . --platforms ios --org dev.puffpuff --project-name push_apple_example
git restore analysis_options.yaml      # flutter create replaces it
flutter run
```

Then, from another terminal in the same folder, send the simulator a push:

```sh
xcrun simctl push booted dev.puffpuff.pushAppleExample roast.apns
```

* With the app in front, "Last push" shows *Roast ready*.
* With the app behind or closed, the system shows the push; a tap opens
  the *Roast ready* screen.

The simulator shows a push only after notifications are allowed: press
**Turn pushes on** once and answer the system's question. A device token
appears only if the app has the *Push Notifications* capability, which
needs a development team in Xcode; arriving pushes and taps work without
it.

The app:

```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await usePush(AppleCarrier());
  runApp(App(title: 'Push', home: home, screens: [roast]));
}
```
