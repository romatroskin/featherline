# Notifications

```dart
await notify('Buy milk', at: tomorrowAt9, id: 'todo-1', open: '/todos/1');
await cancelNotice('todo-1');
await cancelAllNotices();            // every one, as when the user signs out
```

`notify` shows a notification now, or at a time. `open` is the path of the
screen a tap opens, also when the tap starts the app. The first call asks
for permission. `scheduledNotices()` lists what is still to come.

To reach the device, add the `featherline_notifications` package and call
`await useDeviceNotifications()` in `main`. Without it, and in tests,
examples and Plume, notifications stay in memory, where a test can read
them and tap one:

```dart
final system = MemoryNotifier();
useNotifier(system);
...
system.tap('todo-1');   // as if the user tapped it
```

These are notifications the app schedules itself. A message a server
sends to the device is a [push](push-notifications.md).
