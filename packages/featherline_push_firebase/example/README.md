# Example

A small app to see a push from Firebase arrive and open a screen.

The platform folders and your Firebase project's settings are not in the
repository. Make them once:

```sh
cd packages/featherline_push_firebase/example
flutter create . --platforms android,ios --org dev.puffpuff --project-name push_firebase_example
git restore analysis_options.yaml      # flutter create replaces it
dart pub global activate flutterfire_cli
flutterfire configure
flutter run
```

`flutterfire configure` asks which Firebase project to use and writes its
settings into the platform folders. An Android emulator with Google Play
is the quickest place to try: it needs no Apple key.

In the app, press **Turn pushes on**. The terminal prints the device's
token after `PUSH TOKEN:`.

Then, in the Firebase console, under *Messaging*, create a campaign of
*Notifications*, give it a title, and press **Send test message** with the
token.

* With the app in front, "Last push" shows the title.
* With the app behind or closed, the system shows the push.

To see a tap open a screen, send the campaign itself to the app instead of
a test message, and under *Additional options → Custom data* add the key
`open` with the value `/roast`. A tap then opens the *Roast ready* screen.

The app:

```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await usePush(FirebaseCarrier());
  runApp(App(title: 'Push', home: home, screens: [roast]));
}
```
