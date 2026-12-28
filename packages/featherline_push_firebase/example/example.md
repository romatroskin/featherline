# Example

```dart
import 'package:featherline/featherline.dart';
import 'package:featherline_push_firebase/featherline_push_firebase.dart';
import 'package:flutter/widgets.dart';

import 'firebase_options.dart'; // written by `flutterfire configure`

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await usePush(FirebaseCarrier(options: DefaultFirebaseOptions.currentPlatform));
  runApp(App(home: roasts, screens: allScreens));
}
```

Then, where the user turns reminders on:

```dart
final bool on = await push.enable();
```

and once, anywhere, to tell your server where the device is:

```dart
final sendToken = effect(() {
  final String? token = push.token();
  if (token != null && session.isOpen) saveDevice(token);
});
```
