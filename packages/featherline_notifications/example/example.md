# Example

```dart
import 'package:featherline/featherline.dart';
import 'package:featherline_notifications/featherline_notifications.dart';

Future<void> main() async {
  await useDeviceNotifications();
  runApp(App(home: todoList, screens: allScreens));
}
```

Then, anywhere in the app:

```dart
await notify(
  'Buy milk',
  body: 'Oat, two cartons.',
  at: tomorrowAt9,
  id: 'todo-1',          // to replace or cancel it later
  open: '/todos/1',      // the screen a tap opens
);

await cancelNotice('todo-1');
```

The Todo example in the repository uses it:
https://github.com/romatroskin/featherline/tree/main/examples/todo
